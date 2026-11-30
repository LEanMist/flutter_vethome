import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_vethome/pages/cadastro_page.dart';
import 'package:flutter_vethome/pages/entrada_conectada.dart';
import 'package:flutter_vethome/pages/menu_page.dart';
import 'package:flutter_vethome/pages_veterinaria/menu_veterinaria_page.dart';
import 'package:flutter_vethome/repositories/supabase_agendamento_repository.dart';
import 'package:flutter_vethome/repositories/supabase_perfis_repository.dart';
import 'package:flutter_vethome/services/autenticacao_supabase.dart';
import 'package:flutter_vethome/services/sessao_local_storage.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  for (final tipo in TipoContaSupabase.values) {
    testWidgets('abre a área conectada para $tipo', (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final client = SupabaseClient(
        'https://example.test',
        'test-key',
        authOptions: const AuthClientOptions(autoRefreshToken: false),
        httpClient: MockClient((request) async {
          Object? response;
          if (request.url.path == '/auth/v1/token') {
            response = {
              'access_token': 'token',
              'refresh_token': 'refresh',
              'token_type': 'bearer',
              'expires_in': 3600,
              'user': {
                'id': '00000000-0000-0000-0000-000000000001',
                'email': 'ana@example.test',
                'aud': 'authenticated',
                'app_metadata': <String, dynamic>{},
                'user_metadata': <String, dynamic>{},
                'created_at': '2026-01-01T00:00:00Z',
                'email_confirmed_at': '2026-01-01T00:00:00Z',
              },
            };
          } else if (request.url.path.endsWith('/veterinarias')) {
            response = tipo == TipoContaSupabase.veterinaria
                ? (request.headers['accept'] == 'application/vnd.pgrst.object+json'
                    ? {
                        'id': '00000000-0000-0000-0000-000000000001',
                        'nome': 'Veterinária',
                        'data_nascimento': null,
                        'genero': null,
                        'telefone': '',
                        'foto_perfil_path': null,
                        'versao': 1,
                      }
                    : [{'id': '00000000-0000-0000-0000-000000000001'}])
                : [];
          } else if (request.url.path.endsWith('/usuarios')) {
            response = tipo == TipoContaSupabase.usuario
                ? [{
                    'id': '00000000-0000-0000-0000-000000000001',
                    'nome': 'Ana',
                    'data_nascimento': '1990-05-20',
                    'genero': 'feminino',
                    'cpf': '52998224725',
                    'telefone': '11999999999',
                    'cep': '01001000',
                    'endereco': 'Rua',
                    'numero': '1',
                    'complemento': '',
                    'cidade': 'São Paulo',
                    'nome_endereco_principal': 'Casa',
                    'enderecos_adicionais': [],
                    'foto_perfil_path': null,
                    'versao': 1,
                  }]
                : [];
          } else if (request.url.path.endsWith('/pets') ||
              request.url.path.endsWith('/agendamentos_com_status')) {
            response = [];
          } else {
            throw StateError('Requisição inesperada: ${request.url.path}');
          }
          return http.Response(
            jsonEncode(response), 200, request: request,
            headers: {'content-type': 'application/json'},
          );
        }),
      );
      await client.auth.signInWithPassword(
        email: 'ana@example.test', password: 'example',
      );
      final auth = AutenticacaoSupabase(client);
      await tester.pumpWidget(MaterialApp(
        home: EntradaConectada(
          autenticacao: auth,
          storage: SessaoLocalStorage(const EmptyLocalStorage()),
        ),
      ));
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      if (tipo == TipoContaSupabase.usuario) {
        final menu = tester.widget<MenuPage>(find.byType(MenuPage));
        expect(menu.usuarioRepository, isA<SupabaseUsuarioRepository>());
        expect(menu.petRepository, isA<SupabasePetRepository>());
        expect(menu.vacinaRepository, isA<SupabaseVacinaRepository>());
        expect(menu.agendamentoRepository, isA<SupabaseAgendamentoRepository>());
        expect(menu.contatoRepository, isNotNull);
        expect(menu.storageClient, same(client));
      } else if (tipo == TipoContaSupabase.veterinaria) {
        final menu = tester.widget<MenuVeterinariaPage>(find.byType(MenuVeterinariaPage));
        expect(menu.veterinariaRepository, isA<SupabaseVeterinariaRepository>());
        expect(menu.agendamentoRepository, isA<SupabaseAgendamentoRepository>());
        expect(menu.contatoRepository, isNotNull);
      } else {
        final cadastro = tester.widget<InformacoesCadastroPage>(
          find.byType(InformacoesCadastroPage),
        );
        expect(cadastro.emailAutenticado, 'ana@example.test');
        expect(find.text('Senha'), findsNothing);
        expect(find.byTooltip('Sair da conta'), findsOneWidget);
      }
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
