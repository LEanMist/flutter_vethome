import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_vethome/services/autenticacao_supabase.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  for (final tipo in TipoContaSupabase.values) {
    test('identifica $tipo após autenticação', () async {
      final client = _client((request) {
        if (request.url.path == '/auth/v1/token') {
          return _json(request, _session());
        }
        if (request.url.path == '/rest/v1/veterinarias') {
          return _json(
            request,
            tipo == TipoContaSupabase.veterinaria
                ? [
                    {'id': 'id'},
                  ]
                : [],
          );
        }
        if (request.url.path == '/rest/v1/usuarios') {
          return _json(
            request,
            tipo == TipoContaSupabase.usuario
                ? [
                    {'id': 'id'},
                  ]
                : [],
          );
        }
        throw StateError('Requisição inesperada: ${request.url.path}');
      });
      addTearDown(client.dispose);
      expect(
        await AutenticacaoSupabase(client).entrar('USER@example.test', 'senha'),
        tipo,
      );
    });
  }

  test('cadastro envia somente credenciais e aguarda confirmação', () async {
    late Map<String, dynamic> body;
    final client = _client((request) {
      expect(request.url.path, '/auth/v1/signup');
      body = jsonDecode(request.body) as Map<String, dynamic>;
      return _json(request, _user());
    });
    addTearDown(client.dispose);
    await AutenticacaoSupabase(
      client,
    ).cadastrarCredenciais(' USER@example.test ', 'senha');
    expect(body['email'], 'user@example.test');
    expect(body['data'], anyOf(isNull, isEmpty));
    expect(client.auth.currentSession, isNull);
  });

  test('confirma o cadastro com o token de e-mail', () async {
    late Map<String, dynamic> body;
    final client = _client((request) {
      expect(request.url.path, '/auth/v1/verify');
      body = jsonDecode(request.body) as Map<String, dynamic>;
      return _json(request, _session());
    });
    addTearDown(client.dispose);

    await AutenticacaoSupabase(
      client,
    ).confirmarCodigoCadastro(' USER@example.test ', '01234567');

    expect(body['email'], 'user@example.test');
    expect(body['token'], '01234567');
    expect(body['type'], 'signup');
    expect(client.auth.currentUser?.emailConfirmedAt, isNotNull);
  });

  test('reenviar código solicita uma confirmação de cadastro', () async {
    late Map<String, dynamic> body;
    final client = _client((request) {
      expect(request.url.path, '/auth/v1/resend');
      body = jsonDecode(request.body) as Map<String, dynamic>;
      return _json(request, {});
    });
    addTearDown(client.dispose);

    await AutenticacaoSupabase(
      client,
    ).reenviarCodigoCadastro(' USER@example.test ');

    expect(body['email'], 'user@example.test');
    expect(body['type'], 'signup');
  });

  test(
    'erro ao consultar permissões não se torna cadastro incompleto',
    () async {
      final client = _client((request) {
        if (request.url.path == '/auth/v1/token') {
          return _json(request, _session());
        }
        return _json(request, {
          'message': 'Falha no banco',
          'code': '42501',
        }, status: 403);
      });
      addTearDown(client.dispose);
      await expectLater(
        AutenticacaoSupabase(client).entrar('vet@example.test', 'senha'),
        throwsA(isA<PostgrestException>()),
      );
    },
  );

  test('recusa cadastro se o projeto não exigir confirmação', () async {
    final client = _client((request) {
      if (request.url.path == '/auth/v1/signup') {
        return _json(request, _session());
      }
      if (request.url.path == '/auth/v1/logout') {
        return http.Response('', 204, request: request);
      }
      throw StateError('Requisição inesperada');
    });
    addTearDown(client.dispose);
    await expectLater(
      AutenticacaoSupabase(
        client,
      ).cadastrarCredenciais('user@example.test', 'senha'),
      throwsStateError,
    );
    expect(client.auth.currentSession, isNull);
  });
}

SupabaseClient _client(http.Response Function(http.Request) handler) =>
    SupabaseClient(
      'https://example.test',
      'test-key',
      authOptions: const AuthClientOptions(
        autoRefreshToken: false,
        authFlowType: AuthFlowType.implicit,
      ),
      httpClient: MockClient((request) async => handler(request)),
    );

http.Response _json(http.Request request, Object body, {int status = 200}) =>
    http.Response(
      jsonEncode(body),
      status,
      request: request,
      headers: {'content-type': 'application/json'},
    );

Map<String, dynamic> _user() => {
  'id': 'id',
  'aud': 'authenticated',
  'app_metadata': <String, dynamic>{},
  'user_metadata': <String, dynamic>{},
  'created_at': '2026-01-01T00:00:00Z',
  'email_confirmed_at': '2026-01-01T00:00:00Z',
};

Map<String, dynamic> _session() => {
  'access_token': 'token',
  'refresh_token': 'refresh',
  'token_type': 'bearer',
  'expires_in': 3600,
  'user': _user(),
};
