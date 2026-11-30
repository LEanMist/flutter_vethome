import 'package:flutter_vethome/models/agendamento.dart';
import 'package:flutter_vethome/repositories/agendamento_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseAgendamentoRepository extends AgendamentoRepository {
  SupabaseAgendamentoRepository(this.client);

  final SupabaseClient client;

  String _data(DateTime data) =>
      '${data.year.toString().padLeft(4, '0')}-'
      '${data.month.toString().padLeft(2, '0')}-'
      '${data.day.toString().padLeft(2, '0')}';

  Agendamento _agendamento(Map<String, dynamic> row) => Agendamento(
    id: row['id'] as String,
    usuarioId: row['usuario_id'] as String,
    petId: row['pet_id'] as String,
    data: DateTime.parse(row['data'] as String),
    horario: (row['horario'] as String).substring(0, 5),
    servicos: (row['servicos'] as List<dynamic>)
        .map(
          (item) => ServicoAgendamento.fromMap(
            Map<String, Object?>.from(item as Map),
          ),
        )
        .toList(),
    convenio: ConvenioAgendamento.values.byName(row['convenio'] as String),
    endereco: row['endereco'] as String,
    descricao: row['descricao'] as String,
    status: StatusAgendamento.values.byName(row['status'] as String),
    criadoEm: DateTime.parse(row['criado_em'] as String),
  );

  @override
  Future<List<Agendamento>> findAll() => _listar();

  @override
  Future<List<Agendamento>> findByUsuarioId(String usuarioId) =>
      _listar(usuarioId: usuarioId);

  @override
  Future<List<Agendamento>> findByPetId(String petId) => _listar(petId: petId);

  Future<List<Agendamento>> _listar({String? usuarioId, String? petId}) async {
    final agendamentos = <Agendamento>[];
    String? ultimoId;
    const tamanho = 500;
    while (true) {
      var query = client.from('agendamentos_com_status').select();
      if (usuarioId != null) query = query.eq('usuario_id', usuarioId);
      if (petId != null) query = query.eq('pet_id', petId);
      if (ultimoId != null) query = query.gt('id', ultimoId);
      final rows = await query.order('id').limit(tamanho);
      agendamentos.addAll(rows.map(_agendamento));
      if (rows.length < tamanho) break;
      ultimoId = rows.last['id'] as String;
    }
    agendamentos.sort((a, b) {
      final data = a.data.compareTo(b.data);
      if (data != 0) return data;
      final horario = a.horario.compareTo(b.horario);
      return horario != 0 ? horario : a.id!.compareTo(b.id!);
    });
    return agendamentos;
  }

  @override
  Future<Agendamento?> findById(String id) async {
    final row = await client
        .from('agendamentos_com_status')
        .select()
        .eq('id', id)
        .maybeSingle();
    return row == null ? null : _agendamento(row);
  }

  @override
  Future<Set<String>> horariosOcupados(DateTime data) async {
    final rows = await client.rpc(
      'horarios_ocupados',
      params: {'p_data': _data(data)},
    );
    return (rows as List<dynamic>)
        .map(
          (row) => ((row as Map<String, dynamic>)['horario'] as String)
              .substring(0, 5),
        )
        .toSet();
  }

  @override
  Future<Agendamento> save(Agendamento agendamento) async {
    if (agendamento.id != null ||
        agendamento.status != StatusAgendamento.ativo) {
      throw UnsupportedError('Não é possível editar um agendamento.');
    }
    if (client.auth.currentUser?.id != agendamento.usuarioId) {
      throw StateError(
        'Não foi possível identificar o usuário do agendamento.',
      );
    }
    final erros = agendamento.errors;
    if (erros.isNotEmpty) throw ArgumentError(erros.join('; '));
    try {
      final row = await client
          .rpc(
            'criar_agendamento',
            params: {
              'p_pet_id': agendamento.petId,
              'p_data': _data(agendamento.data),
              'p_horario': agendamento.horario,
              'p_servicos': agendamento.servicos.map((s) => s.toMap()).toList(),
              'p_convenio': agendamento.convenio.name,
              'p_endereco': agendamento.endereco,
              'p_descricao': agendamento.descricao,
            },
          )
          .select()
          .single();
      return _agendamento(row);
    } on PostgrestException catch (error) {
      if (error.code == '23505' &&
          error.message.contains('agendamentos_horario_ocupado')) {
        throw const HorarioOcupadoException();
      }
      if (error.code == 'P0001' && error.message == 'Este horário já passou.') {
        throw const HorarioPassadoException();
      }
      rethrow;
    }
  }

  @override
  Future<Agendamento> cancelar(String id, String usuarioId) async {
    if (client.auth.currentUser?.id != usuarioId) {
      throw StateError(
        'Não foi possível identificar o usuário do agendamento.',
      );
    }
    try {
      final row = await client
          .rpc('cancelar_agendamento', params: {'p_id': id})
          .select()
          .single();
      return _agendamento(row);
    } on PostgrestException catch (error) {
      if (error.code == 'P0001' &&
          error.message == 'O prazo de cancelamento terminou.') {
        throw const CancelamentoIndisponivelException();
      }
      rethrow;
    }
  }

  @override
  Future<void> delete(String id) =>
      Future.error(UnsupportedError('Agendamentos não podem ser apagados.'));
}
