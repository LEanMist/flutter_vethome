import 'package:flutter_vethome/models/agendamento.dart';
import 'package:flutter_vethome/models/pet.dart';
import 'package:flutter_vethome/services/fuso_horario.dart';

const vacinasGato = <ServicoAgendamento>[
  ServicoAgendamento(id: 'v3', categoria: CategoriaServico.vacinas, nome: 'V3'),
  ServicoAgendamento(id: 'calicivirose', categoria: CategoriaServico.vacinas, nome: 'Calicivirose'),
  ServicoAgendamento(id: 'rinotraqueite', categoria: CategoriaServico.vacinas, nome: 'Rinotraqueíte'),
  ServicoAgendamento(id: 'v4', categoria: CategoriaServico.vacinas, nome: 'V4'),
  ServicoAgendamento(id: 'v5', categoria: CategoriaServico.vacinas, nome: 'V5'),
  ServicoAgendamento(id: 'antirrabica', categoria: CategoriaServico.vacinas, nome: 'Antirrábica'),
];

const vacinasCachorro = <ServicoAgendamento>[
  ServicoAgendamento(id: 'v8-v10', categoria: CategoriaServico.vacinas, nome: 'V8 e V10'),
  ServicoAgendamento(id: 'cinomose', categoria: CategoriaServico.vacinas, nome: 'Cinomose'),
  ServicoAgendamento(id: 'parvovirose', categoria: CategoriaServico.vacinas, nome: 'Parvovirose'),
  ServicoAgendamento(id: 'adenovirose', categoria: CategoriaServico.vacinas, nome: 'Adenovirose'),
  ServicoAgendamento(id: 'leptospirose', categoria: CategoriaServico.vacinas, nome: 'Leptospirose'),
  ServicoAgendamento(id: 'antirrabica', categoria: CategoriaServico.vacinas, nome: 'Antirrábica'),
  ServicoAgendamento(id: 'giardia', categoria: CategoriaServico.vacinas, nome: 'Giárdia'),
  ServicoAgendamento(id: 'gripe-canina', categoria: CategoriaServico.vacinas, nome: 'Gripe dos canis'),
];

List<ServicoAgendamento> vacinasParaPet(PetType tipo) => switch (tipo) {
  PetType.gato => vacinasGato,
  PetType.cachorro => vacinasCachorro,
  PetType.outro => const [],
};

String descricaoVacina(String id) => switch (id) {
  'v3' => 'Vacina múltipla para doenças infecciosas felinas.',
  'v4' => 'Vacina múltipla para doenças infecciosas felinas.',
  'v5' => 'Vacina múltipla para doenças infecciosas felinas, incluindo FeLV.',
  'calicivirose' => 'Relacionada à prevenção da calicivirose felina.',
  'rinotraqueite' => 'Relacionada à prevenção da rinotraqueíte felina.',
  'v8-v10' => 'Vacina múltipla para doenças infecciosas caninas.',
  'cinomose' => 'Relacionada à prevenção da cinomose canina.',
  'parvovirose' => 'Relacionada à prevenção da parvovirose canina.',
  'adenovirose' => 'Relacionada à prevenção de doenças por adenovírus canino.',
  'leptospirose' => 'Relacionada à prevenção da leptospirose.',
  'antirrabica' => 'Relacionada à prevenção da raiva.',
  'giardia' => 'Relacionada à prevenção da giardíase canina.',
  'gripe-canina' => 'Relacionada à prevenção de doenças respiratórias caninas.',
  _ => throw ArgumentError.value(id, 'id', 'Vacina desconhecida'),
};

class VacinaRegistrada {
  const VacinaRegistrada({
    required this.usuarioId,
    required this.petId,
    required this.servicoId,
    this.aplicadaEm,
    this.proximaEm,
    this.aplicacaoDaProxima,
  });

  final String usuarioId;
  final String petId;
  final String servicoId;
  final DateTime? aplicadaEm;
  final DateTime? proximaEm;
  final DateTime? aplicacaoDaProxima;
}

enum StatusVacina { emBreve, aplicada, emDia, atrasada }

class SituacaoVacina {
  const SituacaoVacina({
    required this.aplicadaEm,
    required this.proximaEm,
    required this.status,
    required this.proximaAgendada,
  });

  final DateTime? aplicadaEm;
  final DateTime? proximaEm;
  final StatusVacina status;
  final bool proximaAgendada;
}

DateTime _dia(DateTime data) => DateTime(data.year, data.month, data.day);

SituacaoVacina situacaoVacina(
  VacinaRegistrada vacina,
  Iterable<Agendamento> agendamentos, {
  DateTime? agora,
}) {
  final hoje = _dia(agora ?? agoraSaoPaulo());
  DateTime? aplicada = vacina.aplicadaEm == null ? null : _dia(vacina.aplicadaEm!);
  DateTime? agendada;
  for (final agendamento in agendamentos) {
    if (agendamento.usuarioId != vacina.usuarioId ||
        agendamento.petId != vacina.petId ||
        !agendamento.servicos.any((servico) =>
            servico.categoria == CategoriaServico.vacinas &&
            servico.id == vacina.servicoId)) {
      continue;
    }
    final data = _dia(agendamento.data);
    if (agendamento.status == StatusAgendamento.concluido &&
        !data.isAfter(hoje) &&
        (aplicada == null || data.isAfter(aplicada))) {
      aplicada = data;
    } else if (agendamento.status == StatusAgendamento.ativo &&
        (agendada == null || data.isBefore(agendada))) {
      agendada = data;
    }
  }
  final proximaInformada = aplicada != null &&
          vacina.aplicacaoDaProxima != null &&
          _dia(vacina.aplicacaoDaProxima!) == aplicada
      ? vacina.proximaEm
      : null;
  final proxima = agendada ?? proximaInformada;
  final status = aplicada == null
      ? StatusVacina.emBreve
      : proxima == null
          ? StatusVacina.aplicada
          : _dia(proxima).isBefore(hoje)
              ? StatusVacina.atrasada
              : StatusVacina.emDia;
  return SituacaoVacina(
    aplicadaEm: aplicada,
    proximaEm: proxima,
    status: status,
    proximaAgendada: agendada != null,
  );
}
