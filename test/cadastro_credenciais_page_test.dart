import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_vethome/pages/cadastro_credenciais_page.dart';
import 'package:flutter_vethome/services/autenticacao_supabase.dart';
import 'package:flutter_vethome/widgets/campo_cadastro.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  for (final tamanho in [const Size(320, 640), const Size(800, 900)]) {
    testWidgets('visibilidade das senhas é independente em $tamanho', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(tamanho);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          home: CadastroCredenciaisPage(
            autenticacao: _FakeAutenticacaoSupabase(),
            entradaOnlineBuilder: (_) => const Scaffold(),
          ),
        ),
      );
      final campos = find.byType(TextField);
      await tester.enterText(campos.at(1), 'SenhaForte123');
      await tester.enterText(campos.at(2), 'SenhaForte123');
      expect(tester.widget<TextField>(campos.at(1)).obscureText, isTrue);
      expect(tester.widget<TextField>(campos.at(2)).obscureText, isTrue);

      await tester.tap(find.byTooltip('Mostrar senha'));
      await tester.pump();
      expect(tester.widget<TextField>(campos.at(1)).obscureText, isFalse);
      expect(tester.widget<TextField>(campos.at(2)).obscureText, isTrue);

      await tester.tap(find.byTooltip('Mostrar confirmação de senha'));
      await tester.pump();
      expect(tester.widget<TextField>(campos.at(2)).obscureText, isFalse);
      await tester.tap(find.byTooltip('Ocultar senha'));
      await tester.pump();
      expect(tester.widget<TextField>(campos.at(1)).obscureText, isTrue);
      expect(tester.widget<TextField>(campos.at(2)).obscureText, isFalse);
      await tester.tap(find.byTooltip('Ocultar confirmação de senha'));
      await tester.pump();
      expect(tester.widget<TextField>(campos.at(2)).obscureText, isTrue);
      expect(
        tester.widget<TextField>(campos.at(1)).controller!.text,
        'SenhaForte123',
      );
      expect(
        tester.widget<TextField>(campos.at(2)).controller!.text,
        'SenhaForte123',
      );
      expect(tester.takeException(), isNull);
    });
  }

  for (final tamanho in [const Size(320, 640), const Size(800, 900)]) {
    testWidgets('card se adapta aos campos de cada etapa em $tamanho', (
      tester,
    ) async {
      final autenticacao = _FakeAutenticacaoSupabase();
      await tester.binding.setSurfaceSize(tamanho);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          home: CadastroCredenciaisPage(
            autenticacao: autenticacao,
            entradaOnlineBuilder: (_) => const Scaffold(),
          ),
        ),
      );

      final card = find.byWidgetPredicate(
        (widget) =>
            widget is Container &&
            widget.decoration is BoxDecoration &&
            (widget.decoration as BoxDecoration).border != null &&
            (widget.decoration as BoxDecoration).color ==
                const Color.fromRGBO(255, 255, 255, 0.2),
      );
      expect(card, findsOneWidget);
      expect(
        find.descendant(of: card, matching: find.byType(CampoCadastro)),
        findsNWidgets(3),
      );
      expect(
        find.descendant(
          of: card,
          matching: find.text('Cadastre seu e-mail e senha para continuar.'),
        ),
        findsNothing,
      );
      expect(
        find.descendant(of: card, matching: find.text('Enviar código')),
        findsNothing,
      );
      final alturaCredenciais = tester.getSize(card).height;

      await tester.enterText(find.byType(TextField).at(0), 'ana@example.test');
      await tester.enterText(find.byType(TextField).at(1), 'SenhaForte123');
      await tester.enterText(find.byType(TextField).at(2), 'SenhaForte123');
      await tester.ensureVisible(find.text('Enviar código'));
      await tester.tap(find.text('Enviar código'));
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: card, matching: find.byType(CampoCadastro)),
        findsOneWidget,
      );
      expect(tester.getSize(card).height, lessThan(alturaCredenciais));
      expect(
        find.descendant(of: card, matching: find.text('Confirmar código')),
        findsNothing,
      );
      final codigo = tester.widget<TextField>(find.byType(TextField));
      expect(codigo.autofocus, isTrue);
      expect(codigo.textInputAction, TextInputAction.done);
      expect(tester.takeException(), isNull);
    });
  }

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
    expect(
      find.text('Informe o código de 8 dígitos enviado por e-mail.'),
      findsOneWidget,
    );
    expect(autenticacao.codigoConfirmado, isNull);

    await tester.enterText(find.byType(TextField), '01234567');
    await tester.tap(find.text('Confirmar código'));
    await tester.pumpAndSettle();

    expect(autenticacao.emailConfirmado, 'ana@example.test');
    expect(autenticacao.codigoConfirmado, '01234567');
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
