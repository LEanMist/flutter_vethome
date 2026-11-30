import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_vethome/models/agendamento.dart';
import 'package:flutter_vethome/repositories/agendamento_repository.dart';
import 'package:flutter_vethome/repositories/supabase_agendamento_repository.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test(
    'consulta disponibilidade compartilhada e converte agendamentos',
    () async {
      final requests = <http.Request>[];
      final client = _client((request) {
        requests.add(request);
        if (request.url.path.endsWith('/horarios_ocupados')) {
          return _json(request, [
            {'horario': '09:00:00'},
            {'horario': '13:00:00'},
          ]);
        }
        if (request.url.path.endsWith('/agendamentos_com_status')) {
          return _json(request, [_row()]);
        }
        throw StateError('Requisição inesperada');
      });
      addTearDown(client.dispose);
      final repo = SupabaseAgendamentoRepository(client);
      final ocupados = await repo.horariosOcupados(DateTime(2100, 1, 2));
      expect(ocupados, {'09:00', '13:00'});
      expect(jsonDecode(requests.first.body), {'p_data': '2100-01-02'});
      final agendamentos = await repo.findByUsuarioId('user');
      expect(agendamentos.single.horario, '09:00');
      expect(agendamentos.single.status, StatusAgendamento.concluido);
      expect(agendamentos.single.servicos.single.nome, 'Vacina');
      expect(requests.last.url.queryParameters['usuario_id'], 'eq.user');
    },
  );

  test('usa sessão autenticada e traduz conflito de horário', () async {
    final client = _client((request) {
      if (request.url.path == '/auth/v1/token') {
        return _json(request, _session());
      }
      if (request.url.path.endsWith('/criar_agendamento')) {
        return _json(request, {
          'code': '23505',
          'message':
              'duplicate key value violates unique constraint "agendamentos_horario_ocupado"',
        }, status: 409);
      }
      throw StateError('Requisição inesperada');
    });
    addTearDown(client.dispose);
    await client.auth.signInWithPassword(
      email: 'a@example.test',
      password: 'example',
    );
    final repo = SupabaseAgendamentoRepository(client);
    await expectLater(repo.save(_novo('outra-pessoa')), throwsStateError);
    await expectLater(
      repo.save(_novo('user')),
      throwsA(isA<HorarioOcupadoException>()),
    );
  });
}

SupabaseClient _client(http.Response Function(http.Request) handler) =>
    SupabaseClient(
      'https://example.test',
      'test-key',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
      httpClient: MockClient((request) async => handler(request)),
    );

http.Response _json(http.Request request, Object data, {int status = 200}) =>
    http.Response(
      jsonEncode(data),
      status,
      request: request,
      headers: {'content-type': 'application/json'},
    );

Map<String, dynamic> _row() => {
  'id': 'appointment',
  'usuario_id': 'user',
  'pet_id': 'pet',
  'data': '2100-01-02',
  'horario': '09:00:00',
  'servicos': [
    {'id': 'vacina', 'categoria': 'vacinas', 'nome': 'Vacina'},
  ],
  'convenio': 'particular',
  'endereco': 'Rua',
  'descricao': '',
  'status': 'concluido',
  'criado_em': '2026-01-01T00:00:00Z',
};

Agendamento _novo(String usuario) => Agendamento(
  usuarioId: usuario,
  petId: 'pet',
  data: DateTime(2100, 1, 2),
  horario: '09:00',
  servicos: const [
    ServicoAgendamento(
      id: 'vacina',
      categoria: CategoriaServico.vacinas,
      nome: 'Vacina',
    ),
  ],
  convenio: ConvenioAgendamento.particular,
);

Map<String, dynamic> _session() => {
  'access_token': 'token',
  'refresh_token': 'refresh',
  'token_type': 'bearer',
  'expires_in': 3600,
  'user': {
    'id': 'user',
    'aud': 'authenticated',
    'app_metadata': <String, dynamic>{},
    'user_metadata': <String, dynamic>{},
    'created_at': '2026-01-01T00:00:00Z',
  },
};
