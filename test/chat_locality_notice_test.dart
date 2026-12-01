import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_vethome/data/vet_repository.dart';
import 'package:flutter_vethome/pages/chat_page.dart';
import 'package:flutter_vethome/theme.dart';

void main() {
  const visibleNotice =
      'Demonstração local: mensagens não são enviadas à veterinária.';

  testWidgets('Chat fica sem aviso repetido em mobile e desktop', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final viewport in [const Size(390, 844), const Size(1200, 900)]) {
      tester.view.physicalSize = viewport;
      await tester.pumpWidget(const MaterialApp(home: ChatScreen()));
      await tester.pumpAndSettle();
      expect(find.text('Chat'), findsOneWidget);
      expect(find.text(visibleNotice), findsNothing);
      expect(
        find.byKey(const ValueKey('chat-conversation-card')),
        findsOneWidget,
      );
      expect(find.byTooltip('Enviar mensagem'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('mensagem digitada é adicionada apenas à conversa local', (
    tester,
  ) async {
    final previous = List.of(VetRepository.chatMessages);
    addTearDown(() {
      VetRepository.chatMessages
        ..clear()
        ..addAll(previous);
    });
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(theme: VetTheme.light(), home: const ChatScreen()),
    );
    final initialCount = VetRepository.chatMessages.length;
    const typed = 'Mensagem somente local de teste';
    final composerField = find.byType(TextField);
    expect(tester.getSize(composerField).height, greaterThanOrEqualTo(44));
    expect(
      tester.getCenter(find.text('Mensagem')).dy,
      closeTo(tester.getCenter(composerField).dy, 2),
    );
    final field = tester.widget<TextField>(composerField);
    expect(field.decoration!.enabledBorder, InputBorder.none);
    expect(field.decoration!.focusedBorder, isA<OutlineInputBorder>());
    expect(field.decoration!.filled, isFalse);

    await tester.enterText(find.byType(TextField), typed);
    await tester.ensureVisible(find.byTooltip('Enviar mensagem'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Enviar mensagem'));
    await tester.pump();

    expect(VetRepository.chatMessages.length, initialCount + 1);
    expect(VetRepository.chatMessages.last.text, typed);
    expect(VetRepository.chatMessages.last.fromClient, isTrue);
    expect(find.text(typed), findsOneWidget);
    expect(find.text(visibleNotice), findsNothing);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      '',
    );
    expect(tester.takeException(), isNull);
  });
}
