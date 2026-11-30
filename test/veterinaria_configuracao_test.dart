import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_vethome/pages/login_page.dart';
import 'package:flutter_vethome/pages_veterinaria/menu_veterinaria_page.dart';
import 'package:flutter_vethome/repositories/usuario_repository.dart';
import 'package:flutter_vethome/repositories/veterinaria_repository.dart';

void main() {
  const email = String.fromEnvironment('VET_DEMO_EMAIL');
  const senha = String.fromEnvironment('VET_DEMO_SENHA');

  testWidgets('configuração de demonstração permite acessar pelo login', (tester) async {
    final repository = InMemoryVeterinariaRepository.fromEnvironment();
    if (email.isEmpty || senha.isEmpty) {
      expect(repository, isNull);
      return;
    }

    expect(repository, isNotNull);
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(
      home: LoginPage(usuarioRepository: InMemoryUsuarioRepository()),
    ));
    await tester.enterText(find.byType(TextField).at(0), email);
    await tester.enterText(find.byType(TextField).at(1), senha);
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();
    expect(find.byType(MenuVeterinariaPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
