import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_vethome/models/agendamento.dart';
import 'package:flutter_vethome/models/usuario.dart';
import 'package:flutter_vethome/pages_veterinaria/detalhes_agendamento_veterinaria_page.dart';
import 'package:flutter_vethome/repositories/agendamento_repository.dart';
import 'package:flutter_vethome/repositories/pet_repository.dart';
import 'package:flutter_vethome/repositories/usuario_repository.dart';
import 'package:flutter_vethome/services/fuso_horario.dart';
import 'package:flutter_vethome/themes/vet_cores.dart';
import 'package:flutter_vethome/widgets/barra_rolagem.dart';
import 'package:flutter_vethome/widgets/calendario.dart';
import 'package:flutter_vethome/widgets/item_agendamento.dart';
import 'package:google_fonts/google_fonts.dart';

class AgendamentosVeterinariaPage extends StatefulWidget {
  const AgendamentosVeterinariaPage({
    super.key,
    required this.agendamentoRepository,
    required this.petRepository,
    required this.usuarioRepository,
    this.ativo = true,
    this.atualizacaoAgendamentos,
  });

  final AgendamentoRepository agendamentoRepository;
  final PetRepository petRepository;
  final UsuarioRepository usuarioRepository;
  final bool ativo;
  final Listenable? atualizacaoAgendamentos;

  @override
  State<AgendamentosVeterinariaPage> createState() => _AgendamentosVeterinariaPageState();
}

class _AgendamentosVeterinariaPageState extends State<AgendamentosVeterinariaPage>
    with WidgetsBindingObserver {
  final _scrollController = ScrollController();
  DateTime _dataSelecionada = hojeSaoPaulo();
  List<Agendamento> _agendamentos = [];
  bool _carregando = true;
  bool _erro = false;
  int _versao = 0;
  Timer? _timer;
  Timer? _timerConsulta;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.atualizacaoAgendamentos?.addListener(_atualizar);
    _atualizar();
    if (widget.ativo) _iniciarConsultaPeriodica();
  }

  @override
  void didUpdateWidget(covariant AgendamentosVeterinariaPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.atualizacaoAgendamentos != widget.atualizacaoAgendamentos) {
      oldWidget.atualizacaoAgendamentos?.removeListener(_atualizar);
      widget.atualizacaoAgendamentos?.addListener(_atualizar);
    }
    if ((!oldWidget.ativo && widget.ativo) ||
        oldWidget.agendamentoRepository != widget.agendamentoRepository) {
      _atualizar();
    }
    if (oldWidget.ativo != widget.ativo) {
      if (widget.ativo) {
        _iniciarConsultaPeriodica();
      } else {
        _timerConsulta?.cancel();
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _atualizar();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.atualizacaoAgendamentos?.removeListener(_atualizar);
    _timer?.cancel();
    _timerConsulta?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  void _atualizar() => unawaited(_carregar());

  void _iniciarConsultaPeriodica() {
    _timerConsulta?.cancel();
    _timerConsulta = Timer.periodic(const Duration(seconds: 15), (_) {
      if (mounted && widget.ativo) unawaited(_carregar(silencioso: true));
    });
  }

  Future<void> _carregar({bool silencioso = false}) async {
    final versao = ++_versao;
    _timer?.cancel();
    setState(() {
      if (!silencioso) _carregando = true;
      _erro = false;
    });
    try {
      final todos = await widget.agendamentoRepository.findAll();
      await widget.petRepository.atualizar();
      if (!mounted || versao != _versao) return;
      final ativos = todos.where((a) => a.status == StatusAgendamento.ativo).toList();
      setState(() {
        _agendamentos = ativos;
        _carregando = false;
      });
      if (ativos.isNotEmpty) {
        final proxima = ativos.map((a) => a.dataHoraConclusao)
            .reduce((a, b) => a.isBefore(b) ? a : b);
        final restante = proxima.difference(DateTime.now());
        _timer = Timer(restante > Duration.zero ? restante : const Duration(minutes: 1), _atualizar);
      }
    } catch (_) {
      if (!mounted || versao != _versao) return;
      setState(() {
        _agendamentos = [];
        _carregando = false;
        _erro = true;
      });
    }
  }

  Future<void> _abrir(Agendamento agendamento) async {
    Usuario? usuario;
    try {
      usuario = await widget.usuarioRepository.carregarDadosAgendamento(
        agendamento.usuarioId,
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Não foi possível carregar os dados do usuário.'),
        ));
      }
      return;
    }
    if (!mounted) return;
    final pet = widget.petRepository.findById(agendamento.petId) ??
        widget.petRepository.findArchivedById(agendamento.petId);
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => DetalhesAgendamentoVeterinariaPage(
        agendamento: agendamento,
        usuario: usuario,
        pet: pet?.usuarioId == agendamento.usuarioId ? pet : null,
      ),
    ));
    if (mounted) _atualizar();
  }

  @override
  Widget build(BuildContext context) {
    final agendamentos = _agendamentos
        .where((a) => DateUtils.isSameDay(a.data, _dataSelecionada)).toList()
      ..sort((a, b) => a.horario.compareTo(b.horario));
    return LayoutBuilder(builder: (context, constraints) {
      final compacto = constraints.maxWidth < 500 || constraints.maxHeight < 700;
      final altura = math.min(compacto ? 380.0 : 500.0, constraints.maxHeight * 0.68);
      return Column(children: [
        CalendarioAgendamento(
          dataSelecionada: _dataSelecionada,
          onDataSelecionada: (data) {
            setState(() => _dataSelecionada = data);
            _atualizar();
          },
          alturaCalendario: altura,
          compacto: compacto,
          permitirDatasPassadas: true,
        ),
        SizedBox(height: compacto ? 20 : 24),
        Expanded(
          child: _carregando
              ? const Center(child: CircularProgressIndicator(color: VetCores.marrom))
              : _erro
                  ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                      const Text('Não foi possível carregar os agendamentos.'),
                      TextButton(onPressed: _atualizar, child: const Text('Tentar novamente')),
                    ]))
                  : agendamentos.isEmpty
                      ? Center(child: Text(
                          'Nenhum agendamento ativo neste dia.',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.comfortaa(color: VetCores.marrom),
                        ))
                      : BarraRolagem(
                          controller: _scrollController,
                          child: ListView.separated(
                            key: const ValueKey('agendamentos-veterinaria'),
                            controller: _scrollController,
                            physics: const ClampingScrollPhysics(),
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                            itemCount: agendamentos.length,
                            separatorBuilder: (_, _) => const SeparadorAgendamento(),
                            itemBuilder: (_, index) => ItemAgendamento(
                              agendamento: agendamentos[index],
                              compacto: compacto,
                              onTap: () => _abrir(agendamentos[index]),
                            ),
                          ),
                        ),
        ),
      ]);
    });
  }
}
