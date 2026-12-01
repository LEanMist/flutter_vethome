import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_vethome/data/local_storage.dart';
import 'package:flutter_vethome/data/vet_repository.dart';
import 'package:flutter_vethome/models/vet_models.dart';
import 'package:flutter_vethome/pages/agenda_page.dart';
import 'package:flutter_vethome/theme/vet_colors.dart';
import 'package:flutter_vethome/widgets/appointment_detail_dialog.dart';

class _MemoryStorage extends LocalStorage {
  LocalState? snapshot;

  @override
  Future<LocalLoadResult> load() async => snapshot == null
      ? const LocalLoadResult.empty()
      : LocalLoadResult.valid(snapshot!);

  @override
  Future<void> save(LocalState state) async {
    snapshot = state;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _MemoryStorage storage;

  setUp(() async {
    storage = _MemoryStorage();
    await VetRepository.initialize(storage: storage);
  });

  test('exclusão remove o objeto exato e persiste o estado', () async {
    final pet = VetRepository.pets.first;
    final appointment = Agendamento(
      data: DateTime(2026, 1, 13, 12),
      tipo: 'Consulta de retorno',
      veterinario: 'Dra. Exemplo',
      local: 'Clínica VetHome',
      status: StatusAgendamento.confirmado,
    );
    VetRepository.addAgendamento(pet.id, appointment);
    expect(await VetRepository.flush(), isTrue);

    expect(VetRepository.removeAgendamento(pet.id, appointment), isTrue);
    expect(await VetRepository.flush(), isTrue);
    expect(VetRepository.realAppointments(pet.id), isEmpty);
    expect(storage.snapshot?.appointments[pet.id] ?? [], isEmpty);
    expect(VetRepository.removeAgendamento(pet.id, appointment), isFalse);
  });

  testWidgets(
    'Agenda mobile marca consultas reais com ponto branco e as anuncia',
    (tester) async {
      final semantics = tester.ensureSemantics();
      try {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final pet = VetRepository.pets.first;
        final appointment = Agendamento(
          data: DateTime(2026, 2, 18, 10),
          tipo: 'Hemograma + Ureia + V8',
          veterinario: 'Dra. Exemplo',
          local: 'Clínica VetHome',
          status: StatusAgendamento.confirmado,
        );
        // Conclui a gravação antes de sair do teste para não deixar uma Future
        // da zona assíncrona de testWidgets pendente no próximo setUp().
        await tester.runAsync(() async {
          VetRepository.addAgendamento(pet.id, appointment);
          expect(await VetRepository.flush(), isTrue);
        });

        await tester.pumpWidget(
          MaterialApp(home: AgendaScreen(initialDate: appointment.data)),
        );
        await tester.pumpAndSettle();
        expect(find.text('Hemograma + 2'), findsOneWidget);
        final title = tester.widget<Text>(find.text('Hemograma + 2'));
        expect(title.style?.color, Colors.white);
        expect(
          tester.widget<Text>(find.text('10:00').last).style?.color,
          Colors.black,
        );
        expect(
          find.bySemanticsLabel(
            RegExp('Hemograma \\+ Ureia \\+ V8.*${pet.name}'),
          ),
          findsOneWidget,
        );

        final date = find.byKey(
          const ValueKey('calendar-date-semantics-2026-2-18'),
        );
        expect(date, findsOneWidget);
        expect(
          tester.getSemantics(date).getSemanticsData().label,
          'quarta-feira, 18 de fevereiro de 2026, possui agendamento',
        );
        final surface = find.byKey(
          const ValueKey('calendar-2026-2-18-surface'),
        );
        expect(surface, findsOneWidget);
        final indicator = find.descendant(
          of: surface,
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is CircleAvatar &&
                widget.radius == 2 &&
                widget.backgroundColor == Colors.white,
          ),
        );
        expect(
          indicator,
          findsOneWidget,
          reason: 'A data ocupada deve mostrar o ponto abaixo do número',
        );
        expect(
          tester.widget<CircleAvatar>(indicator).backgroundColor,
          Colors.white,
        );
        expect(
          tester.getCenter(indicator).dy,
          greaterThan(
            tester
                .getCenter(
                  find.descendant(of: surface, matching: find.text('18')),
                )
                .dy,
          ),
        );
        final emptyDay = find.byKey(
          const ValueKey('calendar-2026-2-17-surface'),
        );
        expect(
          find.descendant(of: emptyDay, matching: find.byType(CircleAvatar)),
          findsNothing,
        );
        expect(tester.takeException(), isNull);
      } finally {
        semantics.dispose();
      }
    },
  );

  testWidgets('Agenda mantém Nova Consulta visível sem rolar em dia cheio', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final date = DateTime(2026, 2, 18);
    final pet = VetRepository.pets.first;
    await tester.runAsync(() async {
      for (var index = 0; index < 4; index++) {
        VetRepository.addAgendamento(
          pet.id,
          Agendamento(
            data: DateTime(2026, 2, 18, 9 + index),
            tipo: 'Consulta $index',
            veterinario: 'Dra. Exemplo',
            local: 'Clínica VetHome',
            status: StatusAgendamento.confirmado,
          ),
        );
      }
      expect(await VetRepository.flush(), isTrue);
    });

    await tester.pumpWidget(MaterialApp(home: AgendaScreen(initialDate: date)));
    await tester.pumpAndSettle();

    final action = find.byKey(const ValueKey('agenda-new-appointment-target'));
    expect(
      find.byKey(const ValueKey('agenda-sticky-action-footer')),
      findsOneWidget,
    );
    expect(tester.getRect(action).top, greaterThanOrEqualTo(0));
    expect(
      tester.getRect(action).bottom,
      lessThanOrEqualTo(tester.getRect(find.byTooltip('Configurações')).top),
    );

    await tester.tap(action);
    await tester.pumpAndSettle();
    expect(find.text('Escolha seu Pet'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('cartão da Agenda acomoda nome ampliado e anuncia o serviço', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final originalPet = VetRepository.pets.first;
    final pet = originalPet.copyWith(name: 'Rambo Augusto da Silva');
    VetRepository.pets[0] = pet;
    final appointment = Agendamento(
      data: DateTime(2026, 2, 18, 10),
      endDate: DateTime(2026, 2, 18, 11),
      tipo: 'Consulta dermatológica, hemograma e ultrassonografia',
      veterinario: 'Dra. Exemplo',
      local: 'Clínica VetHome',
      status: StatusAgendamento.confirmado,
    );
    await tester.runAsync(() async {
      VetRepository.addAgendamento(pet.id, appointment);
      expect(await VetRepository.flush(), isTrue);
    });

    Future<void> showAtTextScale(double textScale) async {
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: AgendaScreen(initialDate: appointment.data),
        ),
      );
      await tester.pumpAndSettle();
    }

    final card = find.byKey(
      ValueKey(
        'agenda-appointment-${appointment.data.microsecondsSinceEpoch}-${appointment.tipo}',
      ),
    );

    await showAtTextScale(1);
    final normalHeight = tester.getSize(card).height;
    expect(normalHeight, greaterThanOrEqualTo(50));
    expect(find.text(appointment.tipo), findsOneWidget);

    await showAtTextScale(2);
    expect(tester.getSize(card).height, greaterThan(normalHeight));
    expect(tester.getSize(find.text(appointment.tipo)).height, greaterThan(50));
    final accessibleCard = find.byWidgetPredicate(
      (widget) =>
          widget is Semantics &&
          widget.properties.label?.contains(appointment.tipo) == true &&
          widget.properties.label?.contains(pet.name) == true,
    );
    expect(accessibleCard, findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('consulta real abre o cartão Figma e pode ser excluída', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final pet = VetRepository.pets.first;
    final appointment = Agendamento(
      data: DateTime(2026, 1, 13, 12),
      tipo: 'Consulta de retorno',
      veterinario: 'Dra. Exemplo',
      local: 'Clínica VetHome',
      status: StatusAgendamento.confirmado,
      descricao: 'Acompanhamento do tratamento.',
    );
    VetRepository.addAgendamento(pet.id, appointment);
    await tester.pump();

    await tester.pumpWidget(
      MaterialApp(home: AgendaScreen(initialDate: appointment.data)),
    );
    await tester.pumpAndSettle();

    final appointmentCard = find.byKey(
      ValueKey(
        'agenda-appointment-${appointment.data.microsecondsSinceEpoch}-${appointment.tipo}',
      ),
    );
    expect(appointmentCard, findsOneWidget);
    await tester.tap(appointmentCard);
    await tester.pumpAndSettle();

    final detail = find.byKey(const ValueKey('appointment-detail-dialog'));
    expect(detail, findsOneWidget);
    final surface = find.byKey(const ValueKey('appointment-detail-surface'));
    expect(tester.getSize(surface), const Size(390, 381));
    final surfaceRect = tester.getRect(surface);
    final ring = find.byKey(const ValueKey('appointment-detail-ring'));
    expect(ring, findsOneWidget);
    expect(
      tester.getRect(ring),
      Rect.fromLTWH(surfaceRect.left + 29.5, surfaceRect.top + 120.5, 141, 141),
    );
    final ringWidget = tester.widget<SvgPicture>(ring);
    expect(ringWidget.width, 141);
    expect(ringWidget.height, 141);
    final deleteTarget = find.byKey(
      const ValueKey('appointment-detail-delete-target'),
    );
    final deleteVisual = find.byKey(
      const ValueKey('appointment-detail-delete'),
    );
    expect(tester.getSize(deleteTarget), const Size(109, 48));
    final deleteVisualRect = tester.getRect(deleteVisual);
    expect(deleteVisualRect.left, closeTo(surfaceRect.left + 140, .01));
    expect(deleteVisualRect.top, closeTo(surfaceRect.top + 307, .01));
    expect(deleteVisualRect.width, closeTo(109, .01));
    expect(deleteVisualRect.height, closeTo(41, .01));
    expect(
      find.descendant(of: detail, matching: find.text(pet.name)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: detail, matching: find.text(appointment.tipo)),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: detail,
        matching: find.textContaining('Acompanhamento do tratamento.'),
      ),
      findsOneWidget,
    );
    final description = tester.widget<Text>(
      find.descendant(
        of: detail,
        matching: find.textContaining('Acompanhamento do tratamento.'),
      ),
    );
    expect(description.style?.color, VetColors.calendarTextOnRose);

    final targetRect = tester.getRect(deleteTarget);
    final visibleRect = tester.getRect(deleteVisual);
    final expandedHitPoint = Offset(targetRect.center.dx, targetRect.top + 1);
    expect(visibleRect.contains(expandedHitPoint), isFalse);
    await tester.tapAt(expandedHitPoint);
    await tester.pumpAndSettle();
    expect(find.text('Excluir consulta?'), findsOneWidget);
    expect(find.textContaining('deste dispositivo?'), findsOneWidget);

    await tester.tap(find.text('Excluir'));
    await tester.pump();
    await tester.pumpAndSettle();
    expect(VetRepository.realAppointments(pet.id), isEmpty);
    expect(find.text(appointment.tipo), findsNothing);

    await tester.tap(
      find.byKey(
        ValueKey(
          'agenda-appointment-${DateTime(2026, 1, 13, 10).microsecondsSinceEpoch}-Hemograma',
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('appointment-detail-dialog')),
      findsNothing,
    );
    expect(tester.takeException(), isNull);

    tester.view.physicalSize = const Size(320, 640);
    var narrowDeleteTapped = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AppointmentDetailDialog(
            pet: pet,
            appointment: appointment,
            onDelete: () => narrowDeleteTapped = true,
          ),
        ),
      ),
    );
    final narrowSurface = tester.getRect(
      find.byKey(const ValueKey('appointment-detail-surface')),
    );
    final narrowTarget = find.byKey(
      const ValueKey('appointment-detail-delete-target'),
    );
    final narrowVisual = find.byKey(
      const ValueKey('appointment-detail-delete'),
    );
    final narrowScale = 320 / 390;
    expect(
      tester.getRect(ring),
      Rect.fromLTWH(
        narrowSurface.left + 29.5 * narrowScale,
        narrowSurface.top + 120.5 * narrowScale,
        141 * narrowScale,
        141 * narrowScale,
      ),
    );
    final narrowTargetRect = tester.getRect(narrowTarget);
    final narrowVisualRect = tester.getRect(narrowVisual);
    expect(narrowTargetRect.height, 48);
    expect(narrowVisualRect.height, closeTo(41 * narrowScale, .01));
    expect(
      narrowVisualRect.left,
      closeTo(narrowSurface.left + 140 * narrowScale, .01),
    );
    expect(
      narrowVisualRect.top,
      closeTo(
        narrowSurface.top + 307 * narrowScale + 188 * (1 - narrowScale),
        .01,
      ),
    );
    final narrowHitPoint = Offset(
      narrowTargetRect.center.dx,
      narrowTargetRect.top + 1,
    );
    expect(narrowVisualRect.contains(narrowHitPoint), isFalse);
    await tester.tapAt(narrowHitPoint);
    await tester.pump();
    expect(narrowDeleteTapped, isTrue);
    expect(tester.takeException(), isNull);
  });
}
