import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_vethome/models/agendamento.dart';
import 'package:flutter_vethome/repositories/agendamento_repository.dart';
import 'package:flutter_vethome/repositories/pet_repository.dart';
import 'package:flutter_vethome/themes/vet_cores.dart';
import 'package:flutter_vethome/widgets/barra_rolagem.dart';
import 'package:flutter_vethome/widgets/cartao_historico_agendamento.dart';
import 'package:google_fonts/google_fonts.dart';

class HistoricoVeterinariaPage extends StatefulWidget {
  const HistoricoVeterinariaPage({
    super.key,
    required this.agendamentoRepository,
    required this.petRepository,
  });

  final AgendamentoRepository agendamentoRepository;
  final PetRepository petRepository;

  @override
  State<HistoricoVeterinariaPage> createState() =>
      _HistoricoVeterinariaPageState();
}

class _HistoricoVeterinariaPageState extends State<HistoricoVeterinariaPage>
    with WidgetsBindingObserver {
  final _scrollController = ScrollController();
  List<_ItemHistoricoVeterinaria> _historico = [];
  bool _carregando = true;
  bool _erro = false;
  int _versao = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_carregar());
  }

  @override
  void didUpdateWidget(covariant HistoricoVeterinariaPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.agendamentoRepository != widget.agendamentoRepository ||
        oldWidget.petRepository != widget.petRepository) {
      unawaited(_carregar());
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_carregar());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _carregar() async {
    final versao = ++_versao;
    _timer?.cancel();
    setState(() {
      _carregando = true;
      _erro = false;
    });
    try {
      final agendamentos = await widget.agendamentoRepository.findAll();
      await widget.petRepository.atualizar();
      if (!mounted || versao != _versao) return;
      final concluidos =
          agendamentos
              .where(
                (agendamento) =>
                    agendamento.status == StatusAgendamento.concluido,
              )
              .toList()
            ..sort((a, b) {
              final porData = b.data.compareTo(a.data);
              return porData != 0 ? porData : a.horario.compareTo(b.horario);
            });
      final itens = concluidos
          .map(
            (agendamento) => _ItemHistoricoVeterinaria(
              agendamento: agendamento,
              pet: _nomePet(agendamento),
            ),
          )
          .toList();
      setState(() {
        _historico = itens;
        _carregando = false;
      });
      final ativos = agendamentos.where(
        (agendamento) => agendamento.status == StatusAgendamento.ativo,
      );
      if (ativos.isNotEmpty) {
        final proxima = ativos
            .map((agendamento) => agendamento.dataHoraConclusao)
            .reduce((a, b) => a.isBefore(b) ? a : b);
        final restante = proxima.difference(DateTime.now());
        _timer = Timer(
          restante > Duration.zero ? restante : const Duration(minutes: 1),
          () => unawaited(_carregar()),
        );
      }
    } catch (_) {
      if (!mounted || versao != _versao) return;
      setState(() {
        _historico = [];
        _carregando = false;
        _erro = true;
      });
    }
  }

  String _data(DateTime data) =>
      '${data.day.toString().padLeft(2, '0')}/'
      '${data.month.toString().padLeft(2, '0')}/${data.year}';

  String _nomePet(Agendamento agendamento) {
    final pet =
        widget.petRepository.findById(agendamento.petId) ??
        widget.petRepository.findArchivedById(agendamento.petId);
    return pet?.usuarioId == agendamento.usuarioId
        ? pet!.nome
        : 'Pet não encontrado';
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: VetCores.rosaFundo,
    body: AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: LayoutBuilder(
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
                child: Padding(
                  padding: const EdgeInsets.only(top: 30),
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: SizedBox(
                      width: double.infinity,
                      height: 60,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Text(
                            'Histórico',
                            style: GoogleFonts.comfortaa(
                              color: VetCores.branco,
                              fontSize: compacto ? 30 : 35,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Positioned(
                            left: 8,
                            child: IconButton(
                              tooltip: 'Voltar',
                              onPressed: () => Navigator.of(context).pop(),
                              icon: const Icon(Icons.arrow_back_rounded),
                              color: VetCores.branco,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    left: MediaQuery.paddingOf(context).left,
                    right: MediaQuery.paddingOf(context).right,
                    bottom: MediaQuery.paddingOf(context).bottom,
                  ),
                  child: _conteudo(compacto),
                ),
              ),
            ],
          );
        },
      ),
    ),
  );

  Widget _conteudo(bool compacto) {
    if (_carregando) {
      return const Center(
        child: CircularProgressIndicator(color: VetCores.marrom),
      );
    }
    if (_erro) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Não foi possível carregar o histórico de agendamentos.',
            ),
            TextButton(
              onPressed: _carregar,
              child: const Text('Tentar novamente'),
            ),
          ],
        ),
      );
    }
    if (_historico.isEmpty) {
      return Center(
        child: Text(
          'Nenhum atendimento concluído encontrado.',
          textAlign: TextAlign.center,
          style: GoogleFonts.comfortaa(color: VetCores.marrom),
        ),
      );
    }
    return BarraRolagem(
      controller: _scrollController,
      child: ListView.builder(
        key: const ValueKey('historico-veterinaria'),
        controller: _scrollController,
        physics: const ClampingScrollPhysics(),
        padding: const EdgeInsets.all(20),
        itemCount: _historico.length,
        itemBuilder: (context, index) {
          final item = _historico[index];
          final agendamento = item.agendamento;
          final primeiraData =
              index == 0 ||
              !DateUtils.isSameDay(
                _historico[index - 1].agendamento.data,
                agendamento.data,
              );
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (primeiraData)
                Padding(
                  padding: EdgeInsets.only(
                    top: index == 0 ? 0 : 12,
                    bottom: 12,
                  ),
                  child: Row(
                    children: [
                      Text(
                        _data(agendamento.data),
                        style: GoogleFonts.comfortaa(
                          color: VetCores.marrom,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Expanded(child: Divider(color: VetCores.marrom50)),
                    ],
                  ),
                ),
              CartaoHistoricoAgendamento(
                agendamento: agendamento,
                pet: item.pet,
                compacto: compacto,
              ),
              const SizedBox(height: 14),
            ],
          );
        },
      ),
    );
  }
}

class _ItemHistoricoVeterinaria {
  const _ItemHistoricoVeterinaria({
    required this.agendamento,
    required this.pet,
  });

  final Agendamento agendamento;
  final String pet;
}
