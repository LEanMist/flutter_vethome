import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_inset_shadow/flutter_inset_shadow.dart' as inset_shadow;

import 'package:flutter_vethome/pages/contato_page.dart';
import 'package:flutter_vethome/repositories/contato_repository.dart';
import 'package:flutter_vethome/themes/vet_cores.dart';
import 'package:google_fonts/google_fonts.dart';

class ContatoVeterinariaPage extends StatefulWidget {
  const ContatoVeterinariaPage({
    super.key,
    this.contatoRepository,
    this.ativo = true,
  });

  final ContatoStore? contatoRepository;
  final bool ativo;

  @override
  State<ContatoVeterinariaPage> createState() => _ContatoVeterinariaPageState();
}

class _ContatoVeterinariaPageState extends State<ContatoVeterinariaPage> {
  List<ConversaContato> _conversas = [];
  Timer? _timer;
  bool _carregando = true;
  bool _atualizando = false;
  String? _erro;

  @override
  void initState() {
    super.initState();
    if (widget.ativo) _iniciar();
  }

  @override
  void didUpdateWidget(covariant ContatoVeterinariaPage oldWidget) {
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

  Future<void> _atualizar() async {
    final repository = widget.contatoRepository;
    if (!mounted ||
        !widget.ativo ||
        repository == null ||
        _atualizando ||
        !(ModalRoute.of(context)?.isCurrent ?? true)) {
      return;
    }
    _atualizando = true;
    try {
      final conversas = await repository.conversasVeterinaria();
      if (!mounted || !widget.ativo) return;
      setState(() {
        _conversas = conversas;
        _carregando = false;
        _erro = null;
      });
    } catch (_) {
      if (mounted && widget.ativo) {
        setState(() {
          _carregando = false;
          _erro =
              'Não foi possível atualizar as conversas. Verifique a conexão.';
        });
      }
    } finally {
      _atualizando = false;
    }
  }

  Future<void> _abrir(ConversaContato conversa) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          backgroundColor: VetCores.rosaFundo,
          body: ChatContato(
            contatoRepository: widget.contatoRepository!,
            usuarioId: conversa.usuarioId,
            nomeUsuario: conversa.nome,
            veterinaria: true,
          ),
        ),
      ),
    );
    if (mounted) await _atualizar();
  }

  @override
  void dispose() {
    _timer?.cancel();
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
              alignment: Alignment.topCenter,
              padding: const EdgeInsets.only(top: 30),
              child: Text(
                'Contato',
                style: GoogleFonts.comfortaa(
                  color: VetCores.branco,
                  fontSize: compacto ? 30 : 35,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 20),
            if (widget.contatoRepository == null)
              const Expanded(
                child: Center(
                  child: Text(
                    'Contato indisponível. Entre em uma conta conectada.',
                  ),
                ),
              )
            else ...[
              if (_erro != null)
                TextButton(
                  onPressed: _atualizar,
                  child: Text('$_erro Toque para tentar novamente.'),
                ),
              Expanded(
                child: _carregando
                    ? const Center(child: CircularProgressIndicator())
                    : _conversas.isEmpty
                    ? _erro == null
                          ? const Center(child: Text('Nenhuma conversa ainda.'))
                          : const SizedBox.shrink()
                    : Center(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(maxWidth: 500),
                          child: Container(
                            margin: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                            decoration: BoxDecoration(
                              color: VetCores.rosaEscuro25,
                              borderRadius: BorderRadius.circular(24),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(24),
                              child: Scrollbar(
                                child: ListView.separated(
                                  padding: const EdgeInsets.all(16),
                                  itemCount: _conversas.length,
                                  separatorBuilder: (_, _) =>
                                      const SizedBox(height: 10),
                                  itemBuilder: (context, index) {
                                    final conversa = _conversas[index];
                                    return Stack(
                                      children: [
                                        Container(
                                          decoration: inset_shadow.BoxDecoration(
                                            color: VetCores.rosaEscuro50,
                                            borderRadius: BorderRadius.circular(30),
                                            boxShadow: [
                                              inset_shadow.BoxShadow(
                                                color: VetCores.sombra,
                                                blurRadius: 1,
                                                offset: Offset(2, 2),
                                                inset: true,
                                              ),
                                            ],
                                          ),
                                          child: Material(
                                            color: Colors.transparent,
                                            borderRadius: BorderRadius.circular(
                                              30,
                                            ),
                                            clipBehavior: Clip.antiAlias,
                                            child: InkWell(
                                              onTap: () => _abrir(conversa),
                                              child: ConstrainedBox(
                                                constraints: BoxConstraints(
                                                  minHeight: 60,
                                                ),
                                                child: Row(
                                                  children: [
                                                    Container(
                                                      width: 60,
                                                      height: 60,
                                                      decoration: inset_shadow.BoxDecoration(
                                                            color: VetCores.rosaFundo,
                                                            shape: BoxShape.circle,
                                                            boxShadow: [
                                                              inset_shadow.BoxShadow(
                                                                color: VetCores.sombra,
                                                                blurRadius: 1,
                                                                offset: Offset(2, 1),
                                                                inset: true,
                                                              ),
                                                            ],
                                                          ),
                                                      child: Icon(
                                                        Icons.person,
                                                        color: VetCores.marrom75,
                                                        size: 40,
                                                      ),
                                                    ),
                                                    const SizedBox(width: 12),
                                                    Expanded(
                                                      child: Padding(
                                                        padding: EdgeInsets.only(
                                                          top: 8,
                                                          bottom: 8,
                                                          right:
                                                              conversa.naoLidas >
                                                                  0
                                                              ? 32
                                                              : 12,
                                                        ),
                                                        child: Column( 
                                                          crossAxisAlignment: CrossAxisAlignment.start,
                                                          mainAxisSize: MainAxisSize.min,
                                                          children: [
                                                            Text(
                                                              conversa.nome,
                                                              maxLines: 1,
                                                              overflow: TextOverflow.ellipsis,
                                                              style: GoogleFonts.montserratAlternates(
                                                                color: VetCores.marrom,
                                                                fontWeight:FontWeight.w500,
                                                                fontSize: 18,
                                                              ),
                                                            ),
                                                            SizedBox(height: 2),
                                                            Text(
                                                              conversa.ultimaMensagem,
                                                              maxLines: 1,
                                                              overflow:TextOverflow.ellipsis,
                                                              style: GoogleFonts.comfortaa(
                                                                color: VetCores.marrom75,
                                                                fontSize: 12,
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                        if (conversa.naoLidas > 0)
                                          Positioned(
                                            top: 0,
                                            right: 0,
                                            child: IgnorePointer(
                                              child: Semantics(
                                                label:
                                                    '${conversa.naoLidas} mensagens não lidas',
                                                child: ExcludeSemantics(
                                                  child: CircleAvatar(
                                                    radius: 14,
                                                    backgroundColor:
                                                        VetCores.rosaFundo,
                                                    foregroundColor:
                                                        VetCores.marrom,
                                                    child: Text(
                                                      conversa.naoLidas > 99
                                                          ? '99+'
                                                          : '${conversa.naoLidas}',
                                                      style: const TextStyle(
                                                        fontSize: 11,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                      ],
                                    );
                                  },
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
              ),
            ],
          ],
        );
      },
    );
  }
}
