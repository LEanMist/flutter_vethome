import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_vethome/models/agendamento.dart';
import 'package:flutter_vethome/models/pet.dart';
import 'package:flutter_vethome/models/vacina.dart';
import 'package:flutter_vethome/repositories/agendamento_repository.dart';
import 'package:flutter_vethome/repositories/vacina_repository.dart';
import 'package:flutter_vethome/services/fuso_horario.dart';
import 'package:flutter_vethome/themes/vet_cores.dart';
import 'package:flutter_vethome/widgets/barra_rolagem.dart';
import 'package:flutter_vethome/widgets/botao_estilizado.dart';
import 'package:flutter_inset_shadow/flutter_inset_shadow.dart' as inset;
import 'package:google_fonts/google_fonts.dart';

class VacinacaoPage extends StatefulWidget {
  const VacinacaoPage({
    super.key,
    required this.pet,
    required this.usuarioId,
    required this.agendamentoRepository,
    required this.vacinaRepository,
    required this.onVoltar,
    this.atualizacaoAgendamentos,
  });

  final Pet pet;
  final String usuarioId;
  final AgendamentoRepository agendamentoRepository;
  final VacinaRepository vacinaRepository;
  final VoidCallback onVoltar;
  final Listenable? atualizacaoAgendamentos;

  @override
  State<VacinacaoPage> createState() => _VacinacaoPageState();
}

class _VacinacaoPageState extends State<VacinacaoPage>
    with WidgetsBindingObserver {
  List<VacinaRegistrada> _vacinas = [];
  List<Agendamento> _agendamentos = [];
  bool _carregando = true;
  bool _erro = false;
  int _versao = 0;
  Timer? _timer;
  final _scrollVacinas = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.atualizacaoAgendamentos?.addListener(_atualizar);
    _atualizar();
  }

  @override
  void didUpdateWidget(covariant VacinacaoPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.atualizacaoAgendamentos != widget.atualizacaoAgendamentos) {
      oldWidget.atualizacaoAgendamentos?.removeListener(_atualizar);
      widget.atualizacaoAgendamentos?.addListener(_atualizar);
    }
    if (oldWidget.pet.id != widget.pet.id ||
        oldWidget.usuarioId != widget.usuarioId ||
        oldWidget.agendamentoRepository != widget.agendamentoRepository ||
        oldWidget.vacinaRepository != widget.vacinaRepository) {
      _atualizar();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _atualizar();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _scrollVacinas.dispose();
    widget.atualizacaoAgendamentos?.removeListener(_atualizar);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _atualizar() => unawaited(_carregar());

  Future<void> _carregar() async {
    final versao = ++_versao;
    _timer?.cancel();
    setState(() {
      _carregando = true;
      _erro = false;
    });
    try {
      final id = widget.pet.id;
      if (id == null || widget.pet.usuarioId != widget.usuarioId) {
        throw StateError('Não foi possível identificar o pet.');
      }
      final vacinas = await widget.vacinaRepository.carregarPet(widget.usuarioId, id);
      final agendamentos = await widget.agendamentoRepository.findByPetId(id);
      if (!mounted || versao != _versao) return;
      setState(() {
        _vacinas = vacinas;
        _agendamentos = agendamentos;
        _carregando = false;
      });
      final agora = DateTime.now();
      var proximaAtualizacao = inicioProximoDiaSaoPaulo(agora);
      for (final agendamento in agendamentos) {
        if (agendamento.usuarioId == widget.usuarioId &&
            agendamento.petId == id &&
            agendamento.status == StatusAgendamento.ativo &&
            agendamento.dataHoraConclusao.isAfter(agora) &&
            agendamento.dataHoraConclusao.isBefore(proximaAtualizacao)) {
          proximaAtualizacao = agendamento.dataHoraConclusao;
        }
      }
      _timer = Timer(proximaAtualizacao.difference(agora), _atualizar);
    } catch (error) {
      if (!mounted || versao != _versao) return;
      setState(() {
        _erro = true;
        _carregando = false;
      });
    }
  }

  String _data(DateTime data) =>
      '${data.day.toString().padLeft(2, '0')}/'
      '${data.month.toString().padLeft(2, '0')}/${data.year}';

  void _mensagem(String texto) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texto)));
  }

  Future<DateTime?> _escolherData({
    required String titulo,
    required DateTime primeira,
    required DateTime ultima,
    DateTime? inicial,
  }) {
    final escolhida = inicial ?? primeira;
    final dataInicial = escolhida.isBefore(primeira)
        ? primeira
        : escolhida.isAfter(ultima)
            ? ultima
            : escolhida;
    return showDatePicker(
      context: context,
      initialDate: dataInicial,
      firstDate: primeira,
      lastDate: ultima,
      helpText: titulo,
      cancelText: 'Cancelar',
      confirmText: 'Confirmar',
      fieldLabelText: 'Data',
      errorFormatText: 'Data inválida',
      errorInvalidText: 'Data fora do período permitido',
    );
  }

  Future<void> _adicionar() async {
    final disponiveis = vacinasParaPet(widget.pet.tipo)
        .where((servico) => !_vacinas.any((v) => v.servicoId == servico.id))
        .toList();
    if (disponiveis.isEmpty) {
      _mensagem('Todas as vacinas disponíveis já foram adicionadas.');
      return;
    }
    final servico = await showModalBottomSheet<ServicoAgendamento>(
      context: context,
      backgroundColor: VetCores.rosaCard,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.7,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'Escolha uma vacina',
                  style: GoogleFonts.comfortaa(
                    color: VetCores.marrom,
                    fontSize: 25  ,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: disponiveis.length,
                  itemBuilder: (context, index) {
                    final item = disponiveis[index];
                    return ListTile(
                      leading: const Icon(Icons.vaccines_outlined, color: VetCores.marrom),
                      title: Text(item.nome),
                      subtitle: Text(descricaoVacina(item.id)),
                      onTap: () => Navigator.pop(context, item),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || servico == null) return;

    DateTime? aplicada;
    final salvar = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, atualizarDialogo) => AlertDialog(
          backgroundColor: VetCores.rosaCard2,
          title: Text(
            servico.nome,
            style: GoogleFonts.comfortaa(
              color: VetCores.marrom,
              fontSize: 25,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'A data de aplicação é opcional.',
                style: GoogleFonts.montserratAlternates(
                  color: VetCores.marrom,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),  
              ),
              SizedBox(height: 14),
              TextButton.icon(
                onPressed: () async {
                  final hoje = hojeSaoPaulo();
                  final nascimento = DateUtils.dateOnly(widget.pet.dataNascimento);
                  final data = await _escolherData(
                    titulo: 'Data de aplicação',
                    primeira: nascimento,
                    ultima: hoje,
                    inicial: aplicada ?? hoje,
                  );
                  if (data != null && context.mounted) {
                    atualizarDialogo(() => aplicada = data);
                  }
                },
                icon: Icon(
                  Icons.calendar_today,
                  color: VetCores.marrom,
                  size: 22,
                ),
                label: Text(
                  aplicada == null ? 
                  'Informar aplicação' : _data(aplicada!),
                  style: GoogleFonts.montserratAlternates(
                    color: VetCores.marrom,
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          actions: [
            BotaoEstilizado(
              onPressed: () => Navigator.pop(context, false), 
              texto: 'Cancelar',
              largura: 120,
              altura: 30,
              tamanhoFonte: 14,
            ),
            SizedBox(width: 8),
            SizedBox(
              width: 110,
              height: 30,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: VetCores.marrom,
                  foregroundColor: VetCores.branco,
                ),
                child: Text(
                  'Salvar',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.comfortaa(
                    color: VetCores.branco,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
    if (!mounted || salvar != true) return;
    try {
      await widget.vacinaRepository.salvarPersistido(VacinaRegistrada(
        usuarioId: widget.usuarioId,
        petId: widget.pet.id!,
        servicoId: servico.id,
        aplicadaEm: aplicada,
      ));
      if (!mounted) return;
      _atualizar();
    } catch (error) {
      if (mounted) _mensagem('Não foi possível adicionar a vacina: $error');
    }
  }

  Future<void> _editarProxima(VacinaRegistrada vacina, SituacaoVacina situacao) async {
    final aplicada = situacao.aplicadaEm;
    if (aplicada == null) return;
    final primeira = aplicada.add(const Duration(days: 1));
    final hoje = hojeSaoPaulo();
    final data = await _escolherData(
      titulo: 'Próxima data informada pelo veterinário',
      primeira: primeira,
      ultima: DateTime(hoje.year + 100, 12, 31),
      inicial: vacina.proximaEm ?? hoje,
    );
    if (!mounted || data == null) return;
    try {
      await widget.vacinaRepository.salvarPersistido(VacinaRegistrada(
        usuarioId: vacina.usuarioId,
        petId: vacina.petId,
        servicoId: vacina.servicoId,
        aplicadaEm: vacina.aplicadaEm,
        proximaEm: data,
        aplicacaoDaProxima: aplicada,
      ));
      if (!mounted) return;
      _atualizar();
    } catch (error) {
      if (mounted) _mensagem('Não foi possível salvar a próxima data: $error');
    }
  }

  Future<void> _excluir(VacinaRegistrada vacina, String nome) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: VetCores.rosaCard2,
        title: Text(
          'Excluir vacina?',
          style: GoogleFonts.montserratAlternates(
            color: VetCores.marrom,
            fontSize: 25,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          'Remover $nome desta lista não altera os agendamentos.',
          style: GoogleFonts.montserratAlternates(
            color: VetCores.marrom,
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
        actions: [
          BotaoEstilizado(
            onPressed: () => Navigator.pop(context, false), 
            texto: 'Cancelar',
            largura: 120,
            altura: 30,
            tamanhoFonte: 14,
          ),
          SizedBox(width: 8),
          SizedBox(
            width: 110,
            height: 30,
            child: ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: VetCores.marrom,
                foregroundColor: VetCores.branco,
              ),
              child: Text(
                'Excluir',
                textAlign: TextAlign.center,
                style: GoogleFonts.comfortaa(
                  color: VetCores.branco,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
    if (!mounted || confirmar != true) return;
    try {
      await widget.vacinaRepository.excluirPersistido(vacina.usuarioId, vacina.petId, vacina.servicoId);
      if (!mounted) return;
      _atualizar();
    } catch (error) {
      if (mounted) _mensagem('Não foi possível excluir a vacina: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final compacto = constraints.maxWidth < 500 || constraints.maxHeight < 700;
      final double alturaCabecalho = compacto ? 120 : 140;
      return Column(
        children: [
          Container(
            height: alturaCabecalho,
            width: double.infinity,
            decoration: const BoxDecoration(
              color: VetCores.rosaEscuro,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(20)),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Text(
                  'Vacinação', 
                  style: GoogleFonts.comfortaa(
                    color: VetCores.branco, 
                    fontSize: compacto ? 30 : 35, 
                    fontWeight: FontWeight.bold,
                  )
                ),
                Positioned(
                  left: 8, 
                  child: IconButton(
                    tooltip: 'Voltar',
                    onPressed: widget.onVoltar,
                    icon: const Icon(Icons.arrow_back_rounded),
                    color: VetCores.branco,
                  )
                ),
              ],
            ),
          ),
          SizedBox(height: compacto ? 8 : 20),
          Expanded(child: _conteudo()),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 22),
            child: BotaoEstilizado(
              texto: 'Adicionar',
              onPressed: _carregando || _erro ? null : _adicionar,
              largura: 140,
              altura: 50,
              tamanhoFonte: 15,
            ),
          ),
        ],
      );
    });
  }

  Widget _conteudo() {
    if (_carregando) {
      return const Center(child: CircularProgressIndicator(color: VetCores.marrom));
    }
    if (_erro) {
      return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Text('Não foi possível carregar as vacinações.'),
        TextButton(onPressed: _atualizar, child: const Text('Tentar novamente')),
      ]));
    }
    if (_vacinas.isEmpty) {
      return Center(child: Text(
        'Nenhuma vacina adicionada.',
        style: GoogleFonts.comfortaa(
          color: VetCores.marrom,
          fontSize: 18,
          fontWeight: FontWeight.w500,
        ),
      ));
    }
    final catalogo = vacinasParaPet(widget.pet.tipo);
    return BarraRolagem(
      controller: _scrollVacinas,
      child: ListView.separated(
        controller: _scrollVacinas,
        padding: const EdgeInsets.fromLTRB(10, 20, 10, 8),
        itemCount: _vacinas.length,
        separatorBuilder: (_, _) => const SizedBox(height: 18),
        itemBuilder: (context, index) {
          final vacina = _vacinas[index];
          final servico = catalogo.where((item) => item.id == vacina.servicoId).firstOrNull;
          if (servico == null) {
            return const Text('Não foi possível identificar uma vacina cadastrada.');
          }
          return _cartao(vacina, servico);
        },
      ),
    );
  }

  Widget _cartao(VacinaRegistrada vacina, ServicoAgendamento servico) {
    final situacao = situacaoVacina(vacina, _agendamentos);
    final (texto, cor, corTexto) = switch (situacao.status) {
      StatusVacina.emBreve => ('Em breve', Colors.amber, VetCores.marrom),
      StatusVacina.aplicada => ('Aplicada', VetCores.rosaEscuro, VetCores.branco),
      StatusVacina.emDia => ('Em dia', Colors.green, VetCores.branco),
      StatusVacina.atrasada => ('Atrasada', VetCores.vermelhoEscuro, VetCores.branco),
    };
    final titulo = GoogleFonts.montserratAlternates(color: VetCores.marrom, fontSize: 18, fontWeight: FontWeight.bold);
    final estilo = GoogleFonts.montserratAlternates(color: VetCores.marrom, fontSize: 15, fontWeight: FontWeight.w500); 
    return Container(
      decoration: inset.BoxDecoration(
        color: VetCores.rosaEscuro25, 
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
            inset.BoxShadow(
              color: VetCores.sombra,
              blurRadius: 1,
              offset: Offset(2, 2),
              inset: true,
            ),
          ],
      ),
      child: ExpansionTile(
        key: ValueKey('vacina-${servico.id}'),
        shape: const RoundedRectangleBorder(),
        leading: Icon(
          Icons.vaccines_outlined, 
          color: VetCores.marrom,
          size: 32,
        ),
        title: Row(
          children: [
            Expanded(child: Text(servico.nome, style: titulo)),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
              decoration: BoxDecoration(color: cor, borderRadius: BorderRadius.circular(12)),
              child: Text(texto, style: TextStyle(color: corTexto, fontSize: 12, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (situacao.aplicadaEm != null) Text('Aplicada: ${_data(situacao.aplicadaEm!)}', style: estilo),
            if (situacao.proximaEm != null)
              Text('Próxima: ${_data(situacao.proximaEm!)}${situacao.proximaAgendada ? ' (agendada)' : ''}', style: estilo),
          ],
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        children: [
          Text(descricaoVacina(servico.id), style: estilo),
          SizedBox(height: 12),
          if (situacao.aplicadaEm != null)
          TextButton.icon(
            onPressed: () => _editarProxima(vacina, situacao),
            icon: Icon(
              Icons.edit_calendar_outlined,
              color: VetCores.marrom,
              size: 22,
            ),
            label: Text(
              'Informar ou editar próxima data',
              style: GoogleFonts.comfortaa(
                color: VetCores.marrom,
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          if (situacao.status == StatusVacina.aplicada)
            Text(
              'Informe a próxima data orientada pelo veterinário.',
              ),
          if (situacao.status == StatusVacina.atrasada)
            Text('Consulte o veterinário e agende a vacinação.'),
          SizedBox(height: 14),
          SizedBox(
            width: 158,
            height: 30,
            child: ElevatedButton.icon(
              onPressed: () => _excluir(vacina, servico.nome),
              style: ElevatedButton.styleFrom(
                  backgroundColor: VetCores.vermelhoEscuro,
                  foregroundColor: VetCores.marrom75,
                ),
              icon: Icon(
                Icons.delete_outline,
                color: VetCores.branco,
              ),
              label: Text(
                'Excluir vacina',
                style: GoogleFonts.comfortaa(
                  color: VetCores.branco,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),       
              ),
            ),
          ),
        ],
      ),
    );
  }
}
