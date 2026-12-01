import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_vethome/data/gabriela_demo_chat.dart';
import 'package:flutter_vethome/models/vet_models.dart';
import 'package:flutter_vethome/pages/gabriela/gabriela_messages_tab.dart';
import 'package:flutter_vethome/theme/vet_colors.dart';
import 'package:flutter_vethome/widgets/chat_bubble.dart';

void main() {
  testWidgets('a conversa longa abre e envia junto à última mensagem', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GabrielaMessagesTab(
            conversations: [
              GabrielaConversation(
                id: 'demo-longa',
                name: 'Consulta de exemplo',
                messages: [
                  for (var i = 0; i < 30; i++)
                    ChatMessage(
                      text: 'Exemplo de mensagem $i',
                      fromClient: true,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    await tester.tap(find.text('Consulta de exemplo'));
    await tester.pumpAndSettle();
    expect(find.text('Exemplo de mensagem 29').hitTestable(), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Mensagem mais recente');
    await tester.tap(find.byTooltip('Enviar mensagem'));
    await tester.pumpAndSettle();
    expect(find.text('Mensagem mais recente').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a conversa curta começa junto ao topo do painel', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: GabrielaMessagesTab())),
    );
    await tester.tap(find.text('Nicolly'));
    await tester.pumpAndSettle();
    final first = find.text('Oi, doutora! Como está o Rambo?');
    expect(tester.widget<Text>(first).style?.color, Colors.white);
    final bubble = find.ancestor(of: first, matching: find.byType(ChatBubble));
    final surface = find.descendant(
      of: bubble,
      matching: find.byType(Container),
    );
    final decoration =
        tester.widget<Container>(surface).decoration! as BoxDecoration;
    expect(decoration.color, VetColors.chatReceivedBubble);
    expect(
      decoration.color!.computeLuminance(),
      greaterThan(const Color(0xFF956464).computeLuminance()),
    );
    expect(find.byTooltip('Voltar para as conversas'), findsOneWidget);
    final list = find.byType(ListView);
    expect(
      tester.getTopLeft(first).dy - tester.getTopLeft(list).dy,
      lessThan(80),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('mostra o estado vazio da lista local', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: GabrielaMessagesTab(conversations: [])),
      ),
    );
    expect(find.text('Nenhuma conversa disponível.'), findsOneWidget);
    expect(find.textContaining('Demonstração local'), findsNothing);
  });

  testWidgets('conversas com o mesmo nome mantêm mensagens separadas', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: GabrielaMessagesTab(
            conversations: [
              GabrielaConversation(id: 'demo-1', name: 'Alex', messages: []),
              GabrielaConversation(id: 'demo-2', name: 'Alex', messages: []),
            ],
          ),
        ),
      ),
    );
    await tester.tap(find.text('Alex').first);
    await tester.pumpAndSettle();
    expect(find.text('Nenhuma mensagem nesta conversa.'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '  ');
    await tester.tap(find.byTooltip('Enviar mensagem'));
    await tester.pumpAndSettle();
    expect(find.text('Nenhuma mensagem nesta conversa.'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Primeira conversa');
    await tester.tap(find.byTooltip('Enviar mensagem'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Voltar para as conversas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Alex').last);
    await tester.pumpAndSettle();
    expect(find.text('Primeira conversa'), findsNothing);
    expect(find.text('Nenhuma mensagem nesta conversa.'), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      isEmpty,
    );
  });

  testWidgets('lista e conversa funcionam em tela curta', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 500);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetViewInsets);

    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: GabrielaMessagesTab())),
    );
    expect(find.text('Chat'), findsOneWidget);
    expect(find.textContaining('Demonstração'), findsNothing);

    final contact = find.text('Rambo');
    await tester.scrollUntilVisible(contact, 100);
    await tester.tap(contact);
    await tester.pumpAndSettle();

    tester.view.viewInsets = const FakeViewPadding(bottom: 240);
    await tester.pumpAndSettle();
    final composer = find.byType(TextField);
    expect(composer.hitTestable(), findsOneWidget);
    await tester.enterText(composer, 'Mensagem de teste');
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await tester.pumpAndSettle();

    expect(find.text('Mensagem de teste'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'rascunhos ficam em suas conversas e prévia mostra mensagem enviada',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: GabrielaMessagesTab())),
      );

      await tester.tap(find.text('Nicolly'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Rascunho da Nicolly');
      await tester.tap(find.byTooltip('Voltar para as conversas'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Caio'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        isEmpty,
      );
      await tester.enterText(find.byType(TextField), 'Mensagem para Caio');
      await tester.tap(find.byTooltip('Enviar mensagem'));
      await tester.pumpAndSettle();
      expect(find.text('Mensagem para Caio'), findsOneWidget);
      await tester.tap(find.byTooltip('Voltar para as conversas'));
      await tester.pumpAndSettle();
      expect(find.text('Mensagem para Caio'), findsOneWidget);

      await tester.tap(find.text('Nicolly'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'Rascunho da Nicolly',
      );
    },
  );
}
