import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_vethome/pages/gabriela/gabriela_area_page.dart';

void main() {
  testWidgets('histórico vazio e suporte exibem o que está disponível', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: GabrielaSettingsTab())),
    );
    expect(find.text('Tema do Aplicativo'), findsNothing);
    await tester.tap(find.text('Histórico'));
    await tester.pumpAndSettle();
    expect(
      find.text('Nenhum atendimento verificado disponível.'),
      findsOneWidget,
    );
    expect(find.text('Olivia · atendimento concluído'), findsNothing);
    Navigator.of(tester.element(find.byType(Dialog))).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Suporte'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'A equipe VetHome ainda não informou os canais oficiais de suporte.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('permite rolar até Sair e voltar ao login único', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 260);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      MaterialApp(
        home: const Scaffold(body: GabrielaSettingsTab()),
        routes: {'/login': (_) => const Scaffold(body: Text('Login Gabriela'))},
      ),
    );
    final exit = find.text('Sair');
    await tester.scrollUntilVisible(exit.hitTestable(), 100);
    await tester.pumpAndSettle();
    expect(exit.hitTestable(), findsOneWidget);
    await tester.tap(exit);
    await tester.pumpAndSettle();
    expect(find.text('Login Gabriela'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
