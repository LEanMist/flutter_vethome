import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_vethome/pages/cadastro_credenciais_page.dart';
import 'package:flutter_vethome/services/autenticacao_supabase.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  testWidgets('OTP válido encaminha diretamente para a etapa de perfil', (
    tester,
  ) async {
    final autenticacao = _FakeAutenticacaoSupabase();
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: CadastroCredenciaisPage(
          autenticacao: autenticacao,
          entradaOnlineBuilder: (_) =>
              const Scaffold(body: Center(child: Text('Etapa de perfil'))),
        ),
      ),
    );
    await tester.enterText(find.byType(TextField).at(0), 'ana@example.test');
    await tester.enterText(find.byType(TextField).at(1), 'SenhaForte123');
    await tester.enterText(find.byType(TextField).at(2), 'SenhaForte123');
    await tester.tap(find.text('Enviar código'));
    await tester.pumpAndSettle();

    expect(find.text('Código de confirmação'), findsOneWidget);
    expect(autenticacao.emailEnviado, 'ana@example.test');
    await tester.enterText(find.byType(TextField), '123456');
    await tester.tap(find.text('Confirmar código'));
    await tester.pumpAndSettle();

    expect(autenticacao.emailConfirmado, 'ana@example.test');
    expect(autenticacao.codigoConfirmado, '123456');
    expect(find.text('Etapa de perfil'), findsOneWidget);
  });

  testWidgets('mostra o motivo quando o Supabase limita o envio do e-mail', (
    tester,
  ) async {
    final autenticacao = _FakeAutenticacaoSupabase()
      ..erroCadastro = const AuthException(
        'Email rate limit exceeded',
        code: 'over_email_send_rate_limit',
      );
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: CadastroCredenciaisPage(
          autenticacao: autenticacao,
          entradaOnlineBuilder: (_) => const Scaffold(),
        ),
      ),
    );
    await tester.enterText(find.byType(TextField).at(0), 'ana@example.test');
    await tester.enterText(find.byType(TextField).at(1), 'SenhaForte123');
    await tester.enterText(find.byType(TextField).at(2), 'SenhaForte123');
    await tester.tap(find.text('Enviar código'));
    await tester.pumpAndSettle();

    expect(find.textContaining('limite de envio de e-mails'), findsOneWidget);
  });

  testWidgets('explica falha do SMTP ao enviar confirmação', (tester) async {
    final autenticacao = _FakeAutenticacaoSupabase()
      ..erroCadastro = const AuthException(
        '{"code":"unexpected_failure","message":"Error sending confirmation email"}',
      );
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: CadastroCredenciaisPage(
          autenticacao: autenticacao,
          entradaOnlineBuilder: (_) => const Scaffold(),
        ),
      ),
    );
    await tester.enterText(find.byType(TextField).at(0), 'ana@example.test');
    await tester.enterText(find.byType(TextField).at(1), 'SenhaForte123');
    await tester.enterText(find.byType(TextField).at(2), 'SenhaForte123');
    await tester.tap(find.text('Enviar código'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('não conseguiu enviar o e-mail'),
      findsOneWidget,
    );
  });
}

class _FakeAutenticacaoSupabase implements AutenticacaoSupabase {
  String? emailEnviado;
  String? emailConfirmado;
  String? codigoConfirmado;
  AuthException? erroCadastro;

  @override
  SupabaseClient get client => throw UnimplementedError();

  @override
  Future<void> cadastrarCredenciais(String email, String senha) async {
    if (erroCadastro != null) throw erroCadastro!;
    emailEnviado = email;
  }

  @override
  Future<void> confirmarCodigoCadastro(String email, String codigo) async {
    emailConfirmado = email;
    codigoConfirmado = codigo;
  }

  @override
  Future<void> reenviarCodigoCadastro(String email) async {}

  @override
  Future<TipoContaSupabase> entrar(String email, String senha) async =>
      TipoContaSupabase.completarCadastro;

  @override
  Future<TipoContaSupabase> tipoContaAtual() async =>
      TipoContaSupabase.completarCadastro;

  @override
  Future<void> sair() async {}
}
