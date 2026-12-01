import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_vethome/repositories/contato_repository.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('exige uma sessão e não envia mensagens vazias', () async {
    final client = SupabaseClient(
      'https://example.test',
      'test-key',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
      httpClient: MockClient(
        (_) async => throw StateError('Não deveria acessar a rede'),
      ),
    );
    addTearDown(client.dispose);
    final repository = ContatoRepository(client);
    await expectLater(repository.mensagens('u1'), throwsStateError);
    await expectLater(repository.enviar('u1', '   '), throwsArgumentError);
  });

  test('envia como usuário autenticado e lê mensagens e conversas', () async {
    final requests = <http.Request>[];
    final client = SupabaseClient(
      'https://example.test',
      'test-key',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
      httpClient: MockClient((request) async {
        requests.add(request);
        if (request.url.path == '/auth/v1/token') {
          return http.Response(
            jsonEncode({
              'access_token': 'token',
              'refresh_token': 'refresh',
              'token_type': 'bearer',
              'expires_in': 3600,
              'user': {
                'id': 'vet-id',
                'aud': 'authenticated',
                'app_metadata': <String, dynamic>{},
                'user_metadata': <String, dynamic>{},
                'created_at': '2026-01-01T00:00:00Z',
                'email_confirmed_at': '2026-01-01T00:00:00Z',
              },
            }),
            200,
            headers: {'content-type': 'application/json'},
            request: request,
          );
        }
        if (request.method == 'POST' &&
            request.url.path.endsWith('/mensagens')) {
          return http.Response('', 201, request: request);
        }
        if (request.url.path.endsWith('/mensagens')) {
          final linhas = [
            {
              'id': 42,
              'usuario_id': 'u1',
              'autor_id': 'u1',
              'texto': 'd',
              'criada_em': '2026-01-01T00:00:00Z',
              'lida_em': null,
            },
            {
              'id': 43,
              'usuario_id': 'u1',
              'autor_id': 'u1',
              'texto': 'a',
              'criada_em': '2026-01-01T00:00:01Z',
              'lida_em': null,
            },
          ];
          final ordem = request.url.queryParameters['order'];
          return http.Response(
            jsonEncode(
              ordem != null && ordem.startsWith('id.asc')
                  ? linhas
                  : linhas.reversed.toList(),
            ),
            200,
            headers: {'content-type': 'application/json'},
            request: request,
          );
        }
        if (request.url.path.endsWith('/listar_conversas_veterinaria')) {
          return http.Response(
            jsonEncode([
              {
                'usuario_id': 'u1',
                'nome': 'Ana',
                'ultima_mensagem': 'Olá',
                'ultima_mensagem_em': '2026-01-01T00:00:00Z',
                'nao_lidas': 1,
              },
            ]),
            200,
            headers: {'content-type': 'application/json'},
            request: request,
          );
        }
        if (request.url.path.endsWith('/marcar_mensagens_visualizadas')) {
          return http.Response(
            '1',
            200,
            headers: {'content-type': 'application/json'},
            request: request,
          );
        }
        throw StateError('Requisição inesperada: ${request.url.path}');
      }),
    );
    addTearDown(client.dispose);
    await client.auth.signInWithPassword(
      email: 'vet@example.test',
      password: 'example',
    );
    final repository = ContatoRepository(client);
    await repository.enviar('u1', '  Resposta  ');
    final envio = requests.singleWhere(
      (request) =>
          request.method == 'POST' && request.url.path.endsWith('/mensagens'),
    );
    expect(jsonDecode(envio.body), {
      'usuario_id': 'u1',
      'autor_id': 'vet-id',
      'texto': 'Resposta',
    });
    final mensagens = await repository.mensagens('u1');
    final consulta = requests.singleWhere(
      (request) =>
          request.method == 'GET' && request.url.path.endsWith('/mensagens'),
    );
    expect(consulta.url.queryParameters['order'], startsWith('id.asc'));
    expect(mensagens.map((mensagem) => mensagem.texto), ['d', 'a']);
    expect(mensagens.first.autorId, 'u1');
    final conversas = await repository.conversasVeterinaria();
    expect(conversas.single.nome, 'Ana');
    expect(conversas.single.naoLidas, 1);
    expect(await repository.marcarLidas('u1', [42]), 1);
    final leitura = requests.singleWhere(
      (request) => request.url.path.endsWith('/marcar_mensagens_visualizadas'),
    );
    expect(jsonDecode(leitura.body), {
      'p_usuario_id': 'u1',
      'p_mensagem_ids': [42],
    });
  });
}
