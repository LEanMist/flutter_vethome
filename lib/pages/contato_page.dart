import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_inset_shadow/flutter_inset_shadow.dart' as inset;
import 'package:flutter_vethome/repositories/contato_repository.dart';
import 'package:flutter_vethome/repositories/usuario_repository.dart';
import 'package:flutter_vethome/themes/vet_cores.dart';
import 'package:google_fonts/google_fonts.dart';

class ContatoPage extends StatelessWidget {
  const ContatoPage({
    super.key,
    this.usuarioRepository,
    this.usuarioId,
    this.contatoRepository,
    this.ativo = true,
  });

  final UsuarioRepository? usuarioRepository;
  final String? usuarioId;
  final ContatoStore? contatoRepository;
  final bool ativo;

  @override
  Widget build(BuildContext context) {
    final repository = usuarioRepository ?? InMemoryUsuarioRepository.instance;
    final usuario = usuarioId == null ? null : repository.findById(usuarioId!);
    final contato = contatoRepository;
    if (usuarioId == null || contato == null) {
      return const Center(
        child: Text('Contato indisponível. Entre em uma conta conectada.'),
      );
    }
    return ChatContato(
      contatoRepository: contato,
      usuarioId: usuarioId!,
      nomeUsuario: usuario?.nome ?? 'Usuário',
      ativo: ativo,
    );
  }
}

class ChatContato extends StatefulWidget {
  const ChatContato({
    super.key,
    required this.contatoRepository,
    required this.usuarioId,
    required this.nomeUsuario,
    this.veterinaria = false,
    this.ativo = true,
  });

  final ContatoStore contatoRepository;
  final String usuarioId;
  final String nomeUsuario;
  final bool veterinaria;
  final bool ativo;

  @override
  State<ChatContato> createState() => _ChatContatoState();
}

class _ChatContatoState extends State<ChatContato> {
  final _mensagem = TextEditingController();
  final _lista = ScrollController();
  final _areaLista = GlobalKey();
  final _chavesMensagens = <int, GlobalKey>{};
  final _marcadas = <int>{};
  List<MensagemContato> _mensagens = [];
  Timer? _timer;
  bool _carregando = true;
  Completer<void>? _atualizacaoEmCurso;
  bool _enviando = false;
  bool _marcando = false;
  String? _erro;
  String? _erroLeitura;

  @override
  void initState() {
    super.initState();
    _lista.addListener(_agendarLeitura);
    if (widget.ativo) _iniciar();
  }

  @override
  void didUpdateWidget(covariant ChatContato oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.ativo != widget.ativo) {
      if (widget.ativo) {
        _iniciar();
      } else {
        _timer?.cancel();
      }
    }
  }

  void _iniciar() {
    _timer?.cancel();
    WidgetsBinding.instance.addPostFrameCallback((_) => _atualizar());
    _timer = Timer.periodic(const Duration(seconds: 5), (_) => _atualizar());
  }

  bool get _visivel =>
      widget.ativo && (ModalRoute.of(context)?.isCurrent ?? true);

  (int, double)? _ancoraVisivel() {
    final area = _areaLista.currentContext?.findRenderObject();
    if (area is! RenderBox || !area.hasSize) return null;
    final origem = area.localToGlobal(Offset.zero);
    final limites = origem & area.size;
    for (final mensagem in _mensagens) {
      final caixa = _chavesMensagens[mensagem.id]?.currentContext
          ?.findRenderObject();
      if (caixa is RenderBox && caixa.hasSize) {
        final posicao = caixa.localToGlobal(Offset.zero);
        if (limites.overlaps(posicao & caixa.size)) {
          return (mensagem.id, posicao.dy - origem.dy);
        }
      }
    }
    return null;
  }

  Future<void> _atualizar({bool irAoFim = false}) async {
    if (!mounted || !_visivel) return;
    final atualizacaoEmCurso = _atualizacaoEmCurso;
    if (atualizacaoEmCurso != null) {
      if (irAoFim) {
        await atualizacaoEmCurso.future;
        if (mounted && _visivel) await _atualizar(irAoFim: true);
      }
      return;
    }
    final concluida = Completer<void>();
    _atualizacaoEmCurso = concluida;
    try {
      final mensagens = await widget.contatoRepository.mensagens(
        widget.usuarioId,
      );
      if (!mounted || !_visivel) return;
      final tinhaMensagens = _mensagens.isNotEmpty;
      final estavaNoFim =
          !_lista.hasClients ||
          _lista.offset - _lista.position.minScrollExtent < 80;
      final ancora = !irAoFim && tinhaMensagens && !estavaNoFim
          ? _ancoraVisivel()
          : null;
      setState(() {
        _mensagens = mensagens;
        _carregando = false;
        _erro = null;
        final ids = mensagens.map((m) => m.id).toSet();
        _chavesMensagens.removeWhere((id, _) => !ids.contains(id));
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_visivel) return;
        if (_lista.hasClients && (irAoFim || !tinhaMensagens || estavaNoFim)) {
          _lista.jumpTo(_lista.position.minScrollExtent);
        } else if (_lista.hasClients && ancora != null) {
          final area = _areaLista.currentContext?.findRenderObject();
          final caixa = _chavesMensagens[ancora.$1]?.currentContext
              ?.findRenderObject();
          if (area is RenderBox && caixa is RenderBox && caixa.hasSize) {
            final posicaoAtual =
                caixa.localToGlobal(Offset.zero).dy -
                area.localToGlobal(Offset.zero).dy;
            final posicao = (_lista.offset + ancora.$2 - posicaoAtual).clamp(
              _lista.position.minScrollExtent,
              _lista.position.maxScrollExtent,
            );
            _lista.jumpTo(posicao);
          }
        }
        _agendarLeitura();
      });
    } catch (_) {
      if (mounted && _visivel) {
        setState(() {
          _carregando = false;
          _erro =
              'Não foi possível atualizar as mensagens. Verifique a conexão.';
        });
      }
    } finally {
      _atualizacaoEmCurso = null;
      concluida.complete();
    }
  }

  void _agendarLeitura() {
    WidgetsBinding.instance.addPostFrameCallback((_) => _marcarVisiveis());
  }

  Future<void> _marcarVisiveis() async {
    if (!mounted || !_visivel || _marcando) return;
    final area = _areaLista.currentContext?.findRenderObject();
    if (area is! RenderBox || !area.hasSize) return;
    final limites = area.localToGlobal(Offset.zero) & area.size;
    final ids = <int>[];
    for (final mensagem in _mensagens) {
      if (mensagem.autorId == widget.contatoRepository.usuarioAutenticadoId ||
          mensagem.lidaEm != null ||
          _marcadas.contains(mensagem.id)) {
        continue;
      }
      final caixa = _chavesMensagens[mensagem.id]?.currentContext
          ?.findRenderObject();
      if (caixa is RenderBox &&
          caixa.hasSize &&
          limites.overlaps(caixa.localToGlobal(Offset.zero) & caixa.size)) {
        ids.add(mensagem.id);
      }
    }
    if (ids.isEmpty) return;
    _marcando = true;
    try {
      await widget.contatoRepository.marcarLidas(widget.usuarioId, ids);
      _marcadas.addAll(ids);
      if (mounted && _erroLeitura != null) setState(() => _erroLeitura = null);
    } catch (_) {
      if (mounted && _visivel) {
        setState(() => _erroLeitura = 'Não foi possível confirmar a leitura.');
      }
    } finally {
      _marcando = false;
    }
  }

  Future<void> _enviar() async {
    if (_enviando || _mensagem.text.trim().isEmpty) return;
    final texto = _mensagem.text;
    if (texto.trim().length > 4000) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('A mensagem pode ter até 4000 caracteres.'),
        ),
      );
      return;
    }
    setState(() => _enviando = true);
    try {
      await widget.contatoRepository.enviar(widget.usuarioId, texto);
      if (!mounted) return;
      _mensagem.clear();
      await _atualizar(irAoFim: true);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Não foi possível enviar a mensagem. Tente novamente.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _lista.removeListener(_agendarLeitura);
    _lista.dispose();
    _mensagem.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compacto =
            constraints.maxWidth < 500 || constraints.maxHeight < 700;
        return Column(
          children: [
            Container(
              width: double.infinity,
              height: compacto ? 120 : 160,
              decoration: const BoxDecoration(
                color: VetCores.rosaEscuro,
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(20),
                ),
              ),
              padding: const EdgeInsets.only(top: 30),
              child: Stack(
                alignment: Alignment.topCenter,
                children: [
                  if (widget.veterinaria)
                    Positioned(
                      left: 12,
                      top: 0,
                      child: IconButton(
                        tooltip: 'Voltar',
                        color: VetCores.branco,
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.arrow_back),
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 58),
                    child: Text(
                      widget.veterinaria ? widget.nomeUsuario : 'Contato',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.comfortaa(
                        color: VetCores.branco,
                        fontSize: compacto ? 30 : 35,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: compacto ? 20 : 30),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 500),
                  child: Container(
                    width: double.infinity,
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                    padding: const EdgeInsets.all(12),
                    decoration: inset.BoxDecoration(
                      color: VetCores.rosaEscuro25,
                      borderRadius: BorderRadius.circular(35),
                      boxShadow: const [
                        inset.BoxShadow(
                          color: Color.fromARGB(55, 70, 40, 41),
                          blurRadius: 1,
                          offset: Offset(3, 3),
                          inset: true,
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        if (_erro != null || _erroLeitura != null)
                          TextButton(
                            onPressed: () {
                              _atualizar();
                              _agendarLeitura();
                            },
                            child: Text(
                              '${_erro ?? _erroLeitura} Toque para tentar novamente.',
                            ),
                          ),
                        Expanded(
                          child: _carregando
                              ? const Center(child: CircularProgressIndicator())
                              : _mensagens.isEmpty
                              ? _erro == null
                                    ? const Center(
                                        child: Text('Nenhuma mensagem ainda.'),
                                      )
                                    : const SizedBox.shrink()
                              : Scrollbar(
                                  controller: _lista,
                                  child: ListView.builder(
                                    key: _areaLista,
                                    controller: _lista,
                                    reverse: true,
                                    padding: const EdgeInsets.all(4),
                                    itemCount: _mensagens.length,
                                    findChildIndexCallback: (key) {
                                      if (key is! ValueKey<int>) return null;
                                      final index = _mensagens.indexWhere(
                                        (m) => m.id == key.value,
                                      );
                                      return index < 0
                                          ? null
                                          : _mensagens.length - 1 - index;
                                    },
                                    itemBuilder: (context, index) {
                                      final m =
                                          _mensagens[_mensagens.length -
                                              1 -
                                              index];
                                      final enviada =
                                          m.autorId ==
                                          widget
                                              .contatoRepository
                                              .usuarioAutenticadoId;
                                      return _MensagemChat(
                                        key: ValueKey(m.id),
                                        chaveTexto: _chavesMensagens
                                            .putIfAbsent(
                                              m.id,
                                              () => GlobalKey(),
                                            ),
                                        nome: m.autorId == m.usuarioId
                                            ? widget.nomeUsuario
                                            : 'Veterinária',
                                        texto: m.texto,
                                        enviada: enviada,
                                      );
                                    },
                                  ),
                                ),
                        ),
                        SizedBox(height: compacto ? 15 : 30),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _mensagem,
                                enabled: !_enviando,
                                maxLength: 4000,
                                textAlign: TextAlign.center,
                                cursorColor: VetCores.marrom,
                                onSubmitted: (_) => _enviar(),
                                decoration: InputDecoration(
                                  hintText: 'Mensagem',
                                  counterText: '',
                                  hintStyle: GoogleFonts.comfortaa(
                                    color: VetCores.marrom50,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  filled: true,
                                  fillColor: VetCores.rosaFundo,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 18,
                                    vertical: 12,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(30),
                                    borderSide: BorderSide.none,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            IconButton(
                              tooltip: 'Enviar mensagem',
                              onPressed: _enviando ? null : _enviar,
                              style: IconButton.styleFrom(
                                backgroundColor: VetCores.marrom,
                                foregroundColor: VetCores.branco,
                                shape: const CircleBorder(),
                              ),
                              icon: _enviando
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.send_rounded),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(height: compacto ? 20 : 30),
          ],
        );
      },
    );
  }
}

class _MensagemChat extends StatelessWidget {
  const _MensagemChat({
    super.key,
    required this.chaveTexto,
    required this.nome,
    required this.texto,
    required this.enviada,
  });

  final GlobalKey chaveTexto;
  final String nome;
  final String texto;
  final bool enviada;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: enviada
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        children: [
          Text(
            nome,
            style: GoogleFonts.comfortaa(
              color: VetCores.marrom75,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          Container(
            key: chaveTexto,
            constraints: BoxConstraints(
              maxWidth: MediaQuery.sizeOf(context).width * 0.72,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
            decoration: BoxDecoration(
              color: enviada ? VetCores.marrom50 : const Color(0xFFD8A3A3),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Text(
              texto,
              style: GoogleFonts.comfortaa(
                color: VetCores.branco,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
