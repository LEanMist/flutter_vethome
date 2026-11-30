import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_vethome/models/agendamento.dart';
import 'package:flutter_vethome/repositories/agendamento_repository.dart';
import 'package:flutter_vethome/themes/vet_cores.dart';
import 'package:google_fonts/google_fonts.dart';
import 'botao_estilizado.dart';

class DetalhesAgendamentoDialog extends StatefulWidget {
  const DetalhesAgendamentoDialog({
    super.key,
    required this.agendamento,
    required this.petNome,
    required this.usuarioId,
    required this.repository,
  });

  final Agendamento agendamento;
  final String petNome;
  final String usuarioId;
  final AgendamentoRepository repository;

  @override
  State<DetalhesAgendamentoDialog> createState() =>
      _DetalhesAgendamentoDialogState();
}

class _DetalhesAgendamentoDialogState extends State<DetalhesAgendamentoDialog>
    with WidgetsBindingObserver {
  Timer? _timer;
  bool _cancelando = false;
  String? _erro;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _agendarAtualizacao();
  }

  void _agendarAtualizacao() {
    _timer?.cancel();
    final restante = limiteCancelamentoAgendamento(
      widget.agendamento.data,
      widget.agendamento.horario,
    ).difference(DateTime.now());
    if (restante > Duration.zero) {
      _timer = Timer(restante, () {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _agendarAtualizacao();
      setState(() {});
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  String _data(DateTime data) =>
      '${data.day.toString().padLeft(2, '0')}/'
      '${data.month.toString().padLeft(2, '0')}/${data.year}';

  String _dataHora(DateTime data) =>
      '${_data(data)} às ${data.hour.toString().padLeft(2, '0')}:'
      '${data.minute.toString().padLeft(2, '0')}';

  Future<void> _cancelar() async {
    if (_cancelando) return;
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: VetCores.rosaCard2,
        title: Text(
          'Cancelar agendamento?',
          style: GoogleFonts.comfortaa(
            color: VetCores.marrom,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          'O agendamento será cancelado e permanecerá no histórico.',
          style: GoogleFonts.comfortaa(
            color: VetCores.marrom,
            fontSize: 15,
            fontWeight: FontWeight.w500,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            style: TextButton.styleFrom(
              backgroundColor: VetCores.marrom,
              foregroundColor: VetCores.branco,
            ),
            child: Text(
              'Voltar',
              style: GoogleFonts.comfortaa(
                color: VetCores.branco,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(
              backgroundColor: VetCores.vermelhoEscuro,
              foregroundColor: VetCores.marrom,
            ),
            child: Text(
              'Confirmar cancelamento',
              style: GoogleFonts.comfortaa(
                color: VetCores.branco,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
    if (!mounted || confirmar != true) return;
    setState(() {
      _cancelando = true;
      _erro = null;
    });
    try {
      final id = widget.agendamento.id;
      if (id == null) throw StateError('Não foi possível identificar o agendamento.');
      await widget.repository.cancelar(id, widget.usuarioId);
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) {
        setState(() => _erro = 'Não foi possível cancelar: $error');
      }
    } finally {
      if (mounted) setState(() => _cancelando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final agendamento = widget.agendamento;
    final limite = limiteCancelamentoAgendamento(agendamento.data, agendamento.horario);
    final podeCancelar = agendamento.status == StatusAgendamento.ativo &&
        podeCancelarAgendamento(agendamento.data, agendamento.horario);
    final convenio = switch (agendamento.convenio) {
      ConvenioAgendamento.petlove => 'PetLove',
      ConvenioAgendamento.doglife => 'Doglife',
      ConvenioAgendamento.particular => 'Particular',
    };
    return AlertDialog(
      backgroundColor: VetCores.rosaCard2,
      title: Text(
        'Detalhes do agendamento', 
        textAlign: TextAlign.center,
        style: GoogleFonts.comfortaa(
          color: VetCores.marrom,
          fontWeight: FontWeight.bold,
          fontSize: 22,
        )
      ),
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            _linha('Pet', widget.petNome),
            _linha('Data', _data(agendamento.data)),
            _linha('Horário', agendamento.horario),
            _linha('Serviços', agendamento.servicos.map((s) => s.nome).join(', ')),
            _linha('Convênio', convenio),
            _linha('Endereço', agendamento.endereco),
            _linha('Descrição', agendamento.descricao),
            _linha('Criado em', _dataHora(agendamento.criadoEm)),
            const SizedBox(height: 8),
            Text(
              podeCancelar
                  ? 'Cancelamento disponível antes de ${_dataHora(limite)}.'
                  : 'Não é possivel cancelar este agendamento.',
              style: const TextStyle(color: VetCores.marrom),
            ),
            if (_erro != null) ...[
              const SizedBox(height: 8),
              Text(_erro!, style: const TextStyle(color: VetCores.vermelhoEscuro)),
            ],
          ],
        ),
      ),
      actions: [
        BotaoEstilizado(
          onPressed: _cancelando ? null : () => Navigator.pop(context, false),
          texto:  'Fechar',
          largura: 110,
          altura: 40,
          tamanhoFonte: 12,
        ),
        SizedBox(width: 10),
        SizedBox(
          width: 140,
          height: 40,
          child: ElevatedButton(
            onPressed: podeCancelar && !_cancelando ? _cancelar : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: VetCores.marrom,
              foregroundColor: VetCores.branco,
            ),
            child: Text(
              _cancelando ? 'Cancelando...' : 'Cancelar agendamento',
              textAlign: TextAlign.center,
              style: GoogleFonts.comfortaa(
                color: VetCores.branco,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _linha(String titulo, String valor) => Padding(
    padding: const EdgeInsets.only(bottom: 10),  
    child: Text(
      '$titulo: ${valor.trim().isEmpty ? 'Não informado' : valor}',
      style: GoogleFonts.montserratAlternates(color: VetCores.marrom, fontSize: 15, fontWeight: FontWeight.w500),
    ),
  );
}
