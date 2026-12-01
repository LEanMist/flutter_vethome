import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_vethome/data/vet_repository.dart';
import 'package:flutter_vethome/pages/nova_consulta_page.dart';
import 'package:flutter_vethome/theme/vet_colors.dart';
import 'package:flutter_vethome/widgets/vet/vet_bottom_nav.dart';
import 'package:flutter_vethome/widgets/vet_calendar.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await VetRepository.initialize();
  });

  Future<void> pumpAt(
    WidgetTester tester,
    double width, {
    double height = 844,
    double textScale = 1,
    double keyboardHeight = 0,
    String service = 'Hemograma',
  }) async {
    tester.view.physicalSize = Size(width, height);
    tester.view.devicePixelRatio = 1;
    if (keyboardHeight > 0) {
      tester.view.viewInsets = FakeViewPadding(bottom: keyboardHeight);
      addTearDown(tester.view.resetViewInsets);
    }
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(textScale)),
            child: NovaConsultaPage(
              pet: VetRepository.pets.first,
              service: service,
              plan: 'Particular',
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('cartão de agendamento corresponde à referência no 390', (
    tester,
  ) async {
    await pumpAt(tester, 390);

    expect(
      tester.getSize(
        find.byKey(const ValueKey('appointment-booking-scaled-size')),
      ),
      const Size(390, 538),
    );
    expect(find.text('Hemograma'), findsOneWidget);
    expect(find.text('Particular'), findsOneWidget);
    final card = find.byKey(const ValueKey('appointment-booking-card'));
    expect(find.text(VetRepository.pets.first.name), findsNothing);
    expect(find.byTooltip('Voltar'), findsNothing);
    expect(
      find.byKey(const ValueKey('appointment-booking-pet-icon')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('appointment-booking-description')),
      findsOneWidget,
    );
    final dateButton = find.byKey(const ValueKey('appointment-booking-date'));
    expect(tester.getSize(dateButton), const Size(222, 48));
    final visibleDate = tester.widget<Text>(
      find.descendant(of: dateButton, matching: find.byType(Text)),
    );
    expect(visibleDate.style?.color, Colors.white);
    for (final (id, color) in const [
      ('start-time', Colors.white),
      ('end-time', VetColors.calendarTextOnRose),
      ('address', Colors.white),
      ('plan', VetColors.calendarTextOnRose),
    ]) {
      final value = find.descendant(
        of: find.byKey(ValueKey('appointment-booking-$id')),
        matching: find.byType(Text),
      );
      expect(tester.widget<Text>(value).style?.color, color);
    }
    final description = tester.widget<TextField>(
      find.byKey(const ValueKey('appointment-booking-description')),
    );
    expect(description.style?.color, Colors.white);
    expect(description.decoration?.hintStyle?.color, Colors.white);
    expect(visibleDate.data, contains(', '));
    expect(visibleDate.data, contains(' de '));
    expect(
      find.descendant(
        of: dateButton,
        matching: find.textContaining(RegExp(r'^[A-ZÁÉÍÓÚÂÊÔÃÕ]')),
      ),
      findsOneWidget,
    );
    expect(
      tester
          .getSize(find.byKey(const ValueKey('appointment-booking-start-time')))
          .height,
      48,
    );
    final servicePill = tester.widget<Container>(
      find.byKey(const ValueKey('appointment-booking-service')),
    );
    expect(
      (servicePill.decoration! as BoxDecoration).borderRadius,
      BorderRadius.circular(15),
    );
    final save = find.byKey(const ValueKey('appointment-booking-save'));
    expect(save, findsOneWidget);
    expect(
      find.byKey(const ValueKey('appointment-booking-compact-confirm')),
      findsNothing,
    );
    expect(tester.getSize(save), const Size(117, 51));
    expect(
      tester.getTopLeft(save) - tester.getTopLeft(card),
      const Offset(137, 460),
    );
    final saveVisual = find.byKey(
      const ValueKey('appointment-booking-save-visual'),
    );
    expect(tester.getSize(saveVisual), const Size(117, 51));
    expect(
      tester.getTopLeft(saveVisual) - tester.getTopLeft(card),
      const Offset(137, 460),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('confirmação fica visível em viewports baixos', (tester) async {
    for (final width in [320.0, 390.0]) {
      await pumpAt(tester, width, height: 640);

      final confirm = find.byKey(
        const ValueKey('appointment-booking-compact-confirm'),
      );
      expect(confirm, findsOneWidget);
      expect(tester.widget<ElevatedButton>(confirm).onPressed, isNotNull);
      expect(
        find.byKey(const ValueKey('appointment-booking-save')),
        findsNothing,
      );
      expect(
        tester.getRect(confirm).bottom,
        lessThanOrEqualTo(tester.getTopLeft(find.byType(VetBottomNav)).dy),
        reason:
            'A confirmação deve ficar acima da barra inferior em $width px.',
      );
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('confirmação continua fixa com texto ampliado', (tester) async {
    await pumpAt(tester, 320, height: 720, textScale: 2);

    expect(
      find.byKey(const ValueKey('appointment-booking-compact-confirm')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('appointment-booking-save')),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('confirmação permanece visível com o teclado aberto', (
    tester,
  ) async {
    for (final (width, height, keyboardHeight) in [
      (390.0, 844.0, 300.0),
      (320.0, 640.0, 300.0),
    ]) {
      await pumpAt(
        tester,
        width,
        height: height,
        keyboardHeight: keyboardHeight,
      );

      final confirm = find.byKey(
        const ValueKey('appointment-booking-compact-confirm'),
      );
      final navigation = find.byType(VetBottomNav);
      final visibleBottom = height - keyboardHeight;

      expect(
        confirm,
        findsOneWidget,
        reason:
            'O teclado deve mover a confirmação para o rodapé em $width px.',
      );
      expect(
        tester.getRect(confirm).bottom,
        lessThanOrEqualTo(tester.getTopLeft(navigation).dy),
      );
      expect(tester.getRect(confirm).bottom, lessThanOrEqualTo(visibleBottom));
      expect(
        tester.getRect(navigation).bottom,
        lessThanOrEqualTo(visibleBottom),
      );
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('texto do serviço tem contraste no chip rosa', (tester) async {
    await pumpAt(tester, 390);

    final chip = find.byKey(const ValueKey('appointment-booking-service'));
    final decoration =
        tester.widget<Container>(chip).decoration! as BoxDecoration;
    final effectiveBackground = Color.alphaBlend(
      decoration.color!,
      VetColors.pink,
    );
    final label = tester.widget<Text>(
      find.descendant(of: chip, matching: find.text('Hemograma')),
    );

    expect(label.style!.color, VetColors.calendarTextOnRose);
    expect(
      _contrastRatio(label.style!.color!, effectiveBackground),
      greaterThanOrEqualTo(4.5),
    );
  });

  testWidgets('texto e ícone dos serviços múltiplos têm contraste', (
    tester,
  ) async {
    await pumpAt(tester, 390, service: 'Hemograma + Creatinina + Urina');

    final chip = find.byKey(const ValueKey('appointment-booking-service'));
    final decoration = tester.widget<Ink>(chip).decoration! as BoxDecoration;
    final effectiveBackground = Color.alphaBlend(
      decoration.color!,
      VetColors.pink,
    );
    final label = tester.widget<Text>(
      find.descendant(of: chip, matching: find.text('3 serviços selecionados')),
    );
    final expandIcon = tester.widget<Icon>(
      find.descendant(of: chip, matching: find.byIcon(Icons.expand_more)),
    );

    expect(label.style!.color, VetColors.calendarTextOnRose);
    expect(expandIcon.color, VetColors.calendarTextOnRose);
    expect(
      _contrastRatio(label.style!.color!, effectiveBackground),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      _contrastRatio(expandIcon.color!, effectiveBackground),
      greaterThanOrEqualTo(3),
    );
  });

  testWidgets('cartão reduz na largura de 320 sem overflow', (tester) async {
    await pumpAt(tester, 320);

    final size = tester.getSize(
      find.byKey(const ValueKey('appointment-booking-scaled-size')),
    );
    expect(size.width, 320);
    expect(size.height, closeTo(538 * 320 / 390, .01));
    final scale = size.width / 390;
    for (final key in [
      const ValueKey('appointment-booking-date'),
      const ValueKey('appointment-booking-start-time'),
      const ValueKey('appointment-booking-end-time'),
      const ValueKey('appointment-booking-address'),
      const ValueKey('appointment-booking-save'),
    ]) {
      expect(tester.getRect(find.byKey(key)).height, closeTo(48, .01));
    }
    final dateTarget = tester.getRect(
      find.byKey(const ValueKey('appointment-booking-date')),
    );
    final startTarget = tester.getRect(
      find.byKey(const ValueKey('appointment-booking-start-time')),
    );
    final descriptionLabel = tester.getRect(
      find.text('Adicionar uma descrição'),
    );
    final descriptionRect = tester.getRect(
      find.byKey(const ValueKey('appointment-booking-description')),
    );
    expect(dateTarget.bottom, lessThanOrEqualTo(startTarget.top + .01));
    final addressTarget = tester.getRect(
      find.byKey(const ValueKey('appointment-booking-address')),
    );
    expect(startTarget.bottom, lessThanOrEqualTo(addressTarget.top + .01));
    expect(addressTarget.overlaps(descriptionLabel), isFalse);
    expect(addressTarget.bottom, lessThan(descriptionRect.top));
    final description = tester.widget<TextField>(
      find.byKey(const ValueKey('appointment-booking-description')),
    );
    expect(description.style!.fontSize! * scale, closeTo(12, .01));
    expect(find.byType(TextField), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('appointment-booking-description')),
      'Retorno de exame',
    );
    expect(
      tester
          .widget<TextField>(
            find.byKey(const ValueKey('appointment-booking-description')),
          )
          .controller!
          .text,
      'Retorno de exame',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('data curta cabe a 320 px sem perder a leitura acessível', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    try {
      await pumpAt(tester, 320);

      final dateButton = find.byKey(const ValueKey('appointment-booking-date'));
      final visibleDate = tester.widget<Text>(
        find.descendant(of: dateButton, matching: find.byType(Text)),
      );
      final semanticsNode = tester.getSemantics(dateButton);

      expect(visibleDate.data, matches(RegExp(r'^\d{2}/\d{2}/\d{4}$')));
      expect(visibleDate.overflow, TextOverflow.ellipsis);
      expect(semanticsNode.label, startsWith('Data: '));
      expect(semanticsNode.label, contains('Alterar data'));
      expect(tester.takeException(), isNull);
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('cartão permite consultar todos os serviços selecionados', (
    tester,
  ) async {
    const services = [
      'Hemograma',
      'Creatinina',
      'Urina',
      'V10',
      'Microchipagem',
    ];
    final combined = services.join(' + ');

    for (final width in [390.0, 320.0]) {
      await pumpAt(tester, width, service: combined);
      expect(find.text('5 serviços selecionados'), findsOneWidget);
      final details = find.byKey(
        const ValueKey('appointment-booking-service-details'),
      );
      expect(tester.getRect(details).height, closeTo(48, .01));
      await tester.ensureVisible(details);
      await tester.tap(details);
      await tester.pumpAndSettle();

      expect(find.text('Serviços selecionados'), findsOneWidget);
      for (final name in services) {
        expect(find.text(name), findsOneWidget);
      }
      await tester.tap(find.text('Fechar'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('data e horários preservam os seletores existentes', (
    tester,
  ) async {
    await pumpAt(tester, 390);

    await tester.tap(find.byKey(const ValueKey('appointment-booking-date')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('mobile-calendar-dialog')),
      findsOneWidget,
    );
    expect(find.byType(VetCalendar), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();

    await tester.tap(
      find.byKey(const ValueKey('appointment-booking-start-time')),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('time-choice-panel')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

double _contrastRatio(Color foreground, Color background) {
  final foregroundLuminance = foreground.computeLuminance();
  final backgroundLuminance = background.computeLuminance();
  final lighter = foregroundLuminance > backgroundLuminance
      ? foregroundLuminance
      : backgroundLuminance;
  final darker = foregroundLuminance > backgroundLuminance
      ? backgroundLuminance
      : foregroundLuminance;
  return (lighter + .05) / (darker + .05);
}
