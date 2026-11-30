enum CategoriaServico {
  exames,
  vacinas,
  microchipagem,
  atestados;

  String get label => switch (this) {
    CategoriaServico.exames => 'Exames',
    CategoriaServico.vacinas => 'Vacinas',
    CategoriaServico.microchipagem => 'Microchipagem',
    CategoriaServico.atestados => 'Atestados',
  };
}

enum ConvenioAgendamento { petlove, doglife, particular }

enum StatusAgendamento { ativo, cancelado, concluido }

DateTime dataHoraAgendamento(DateTime data, String horario) {
  if (!RegExp(r'^([01]\d|2[0-3]):[0-5]\d$').hasMatch(horario)) {
    throw FormatException('Horário inválido: $horario');
  }
  final partes = horario.split(':');
  return DateTime(
    data.year,
    data.month,
    data.day,
    int.parse(partes[0]),
    int.parse(partes[1]),
  );
}

bool horarioJaPassou(DateTime data, String horario, {DateTime? agora}) {
  return !dataHoraAgendamento(data, horario).isAfter(agora ?? DateTime.now());
}

DateTime limiteCancelamentoAgendamento(DateTime data, String horario) =>
    dataHoraAgendamento(data, horario).subtract(const Duration(minutes: 30));

bool podeCancelarAgendamento(DateTime data, String horario, {DateTime? agora}) =>
    (agora ?? DateTime.now()).isBefore(limiteCancelamentoAgendamento(data, horario));

class ServicoAgendamento {
  const ServicoAgendamento({
    required this.id,
    required this.categoria,
    required this.nome,
  });

  final String id;
  final CategoriaServico categoria;
  final String nome;

  List<String> get errors => [
    if (id.trim().isEmpty) 'O serviço precisa de um identificador.',
    if (nome.trim().isEmpty) 'O serviço precisa de um nome.',
  ];

  Map<String, Object?> toMap() => {
    'id': id,
    'categoria': categoria.name,
    'nome': nome,
  };

  factory ServicoAgendamento.fromMap(Map<String, Object?> map) {
    return ServicoAgendamento(
      id: map['id'] as String,
      categoria: CategoriaServico.values.byName(map['categoria'] as String),
      nome: map['nome'] as String,
    );
  }
}

class AgendamentoRascunho {
  AgendamentoRascunho({
    required this.usuarioId,
    required this.petId,
    required DateTime data,
    required this.horario,
    List<ServicoAgendamento> servicos = const [],
  }) : data = DateTime(data.year, data.month, data.day),
       servicos = List<ServicoAgendamento>.unmodifiable(servicos);

  final String usuarioId;
  final String petId;
  final DateTime data;
  final String horario;
  final List<ServicoAgendamento> servicos;

  AgendamentoRascunho comServicos(List<ServicoAgendamento> selecionados) {
    return AgendamentoRascunho(
      usuarioId: usuarioId,
      petId: petId,
      data: data,
      horario: horario,
      servicos: selecionados,
    );
  }

  List<String> get errors {
    final validationErrors = <String>[];
    final hoje = DateTime.now();
    final dataSemHora = DateTime(hoje.year, hoje.month, hoje.day);

    if (usuarioId.trim().isEmpty) {
      validationErrors.add('O agendamento precisa de um usuário.');
    }
    if (petId.trim().isEmpty) {
      validationErrors.add('O agendamento precisa de um pet.');
    }
    if (data.isBefore(dataSemHora)) {
      validationErrors.add('A data do agendamento não pode estar no passado.');
    }
    if (!RegExp(r'^([01]\d|2[0-3]):[0-5]\d$').hasMatch(horario)) {
      validationErrors.add('Informe um horário válido no formato HH:mm.');
    } else if (!data.isBefore(dataSemHora) && horarioJaPassou(data, horario)) {
      validationErrors.add('Este horário já passou. Escolha outro horário.');
    }

    return List<String>.unmodifiable(validationErrors);
  }

  Agendamento finalizar({
    required ConvenioAgendamento convenio,
    String endereco = '',
    String descricao = '',
  }) {
    return Agendamento(
      usuarioId: usuarioId,
      petId: petId,
      data: data,
      horario: horario,
      servicos: servicos,
      convenio: convenio,
      endereco: endereco,
      descricao: descricao,
    );
  }
}

class Agendamento {
  Agendamento({
    this.id,
    required this.usuarioId,
    required this.petId,
    required DateTime data,
    required this.horario,
    required List<ServicoAgendamento> servicos,
    required this.convenio,
    this.endereco = '',
    this.descricao = '',
    this.status = StatusAgendamento.ativo,
    DateTime? criadoEm,
  }) : data = DateTime(data.year, data.month, data.day),
       servicos = List<ServicoAgendamento>.unmodifiable(servicos),
       criadoEm = criadoEm ?? DateTime.now();

  final String? id;
  final String usuarioId;
  final String petId;
  final DateTime data;
  final String horario;
  final List<ServicoAgendamento> servicos;
  final ConvenioAgendamento convenio;
  final String endereco;
  final String descricao;
  final StatusAgendamento status;
  final DateTime criadoEm;

  DateTime get dataHoraConclusao =>
      dataHoraAgendamento(data, horario).add(const Duration(hours: 1));

  List<String> get errors {
    final validationErrors = <String>[];
    final hoje = DateTime.now();
    final dataSemHora = DateTime(hoje.year, hoje.month, hoje.day);

    if (usuarioId.trim().isEmpty) {
      validationErrors.add('O agendamento precisa de um usuário.');
    }
    if (petId.trim().isEmpty) {
      validationErrors.add('O agendamento precisa de um pet.');
    }
    if (data.isBefore(dataSemHora)) {
      validationErrors.add('A data do agendamento não pode estar no passado.');
    }
    if (!RegExp(r'^([01]\d|2[0-3]):[0-5]\d$').hasMatch(horario)) {
      validationErrors.add('Informe um horário válido no formato HH:mm.');
    }
    if (servicos.isEmpty) {
      validationErrors.add('Selecione pelo menos um serviço.');
    }
    for (final servico in servicos) {
      validationErrors.addAll(servico.errors);
    }
    if (servicos.map((servico) => servico.id).toSet().length !=
        servicos.length) {
      validationErrors.add('Não repita o mesmo serviço.');
    }
    return List<String>.unmodifiable(validationErrors);
  }

  Agendamento copyWith({
    String? id,
    String? usuarioId,
    String? petId,
    DateTime? data,
    String? horario,
    List<ServicoAgendamento>? servicos,
    ConvenioAgendamento? convenio,
    String? endereco,
    String? descricao,
    StatusAgendamento? status,
    DateTime? criadoEm,
  }) {
    return Agendamento(
      id: id ?? this.id,
      usuarioId: usuarioId ?? this.usuarioId,
      petId: petId ?? this.petId,
      data: data ?? this.data,
      horario: horario ?? this.horario,
      servicos: servicos ?? this.servicos,
      convenio: convenio ?? this.convenio,
      endereco: endereco ?? this.endereco,
      descricao: descricao ?? this.descricao,
      status: status ?? this.status,
      criadoEm: criadoEm ?? this.criadoEm,
    );
  }

  Map<String, Object?> toMap() => {
    'id': id,
    'usuarioId': usuarioId,
    'petId': petId,
    'data': data.toIso8601String(),
    'horario': horario,
    'servicos': servicos.map((servico) => servico.toMap()).toList(),
    'convenio': convenio.name,
    'endereco': endereco,
    'descricao': descricao,
    'status': status.name,
    'criadoEm': criadoEm.toIso8601String(),
  };

  factory Agendamento.fromMap(Map<String, Object?> map) {
    final servicos = (map['servicos'] as List<Object?>? ?? const [])
        .map(
          (servico) => ServicoAgendamento.fromMap(
            Map<String, Object?>.from(servico! as Map),
          ),
        )
        .toList();

    return Agendamento(
      id: map['id'] as String?,
      usuarioId: map['usuarioId'] as String,
      petId: map['petId'] as String,
      data: DateTime.parse(map['data'] as String),
      horario: map['horario'] as String,
      servicos: servicos,
      convenio: ConvenioAgendamento.values.byName(map['convenio'] as String),
      endereco: map['endereco'] as String? ?? '',
      descricao: map['descricao'] as String? ?? '',
      status: switch (map['status'] as String?) {
        null || 'solicitado' || 'confirmado' => StatusAgendamento.ativo,
        final status => StatusAgendamento.values.byName(status),
      },
      criadoEm: DateTime.parse(map['criadoEm'] as String),
    );
  }
}
