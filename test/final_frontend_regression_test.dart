import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_vethome/auth/auth_session.dart';
import 'package:flutter_vethome/auth/authentication.dart';
import 'package:flutter_vethome/data/vet_repository.dart';
import 'package:flutter_vethome/main.dart';
import 'package:flutter_vethome/models/pet_model.dart';
import 'package:flutter_vethome/pages/addresses_page.dart';
import 'package:flutter_vethome/pages/agenda_page.dart';
import 'package:flutter_vethome/pages/detalhes_pet_page.dart';
import 'package:flutter_vethome/pages/editar_pet_page.dart';
import 'package:flutter_vethome/pages/gabriela/gabriela_appointment.dart';
import 'package:flutter_vethome/pages/gabriela/gabriela_appointment_dialog.dart';
import 'package:flutter_vethome/pages/vacinacao_page.dart';
import 'package:flutter_vethome/routes/app_routes.dart';
import 'package:flutter_vethome/theme/vet_colors.dart';
import 'package:flutter_vethome/widgets.dart';
import 'package:flutter_vethome/widgets/vet/vet_bottom_nav.dart';
import 'package:flutter_vethome/widgets/vet/vet_centered_dialog.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/edit_pet_test_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({
      'vethome.themeSeed.v1': 0xFF228844,
    });
  });

  testWidgets('paleta legada e preferência escura não alteram o app', (
    tester,
  ) async {
    final platform = tester.binding.platformDispatcher;
    platform.platformBrightnessTestValue = Brightness.dark;
    platform.defaultRouteNameTestValue = '/__debug-screen-picker';
    addTearDown(platform.clearPlatformBrightnessTestValue);
    addTearDown(platform.clearDefaultRouteNameTestValue);

    await tester.pumpWidget(
      const VetHomeApp(authentication: DemoAuthentication()),
    );
    await tester.pumpAndSettle();
    final theme = Theme.of(tester.element(find.text('Entrar')));
    expect(theme.brightness, Brightness.light);
    expect(theme.colorScheme.primary, VetColors.brown);
    expect(
      find.byKey(const ValueKey('debug-screen-switcher-button')),
      findsNothing,
    );

    final routes = AppRoutes(AuthSession(const DemoAuthentication()));
    for (final path in [
      '/saude',
      '/__debug-screen-picker',
      '/__debug-screen-preview',
    ]) {
      expect(routes.generate(RouteSettings(name: path)), isNull);
    }
    expect(
      routes
          .generate(const RouteSettings(name: '/gabriela/agenda'))
          ?.settings
          .name,
      '/login',
    );
  });

  for (final (count, size) in [
    (1, const Size(390, 844)),
    (2, const Size(360, 800)),
    (4, const Size(320, 500)),
  ]) {
    testWidgets('consulta da veterinária mostra $count serviços em ordem', (
      tester,
    ) async {
      setViewport(tester, size);
      const names = [
        'Hemograma',
        'Creatinina',
        'Avaliação e acompanhamento veterinário com orientação nutricional',
        'Urina',
      ];
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showVetCenteredDialog<void>(
                  context: context,
                  builder: (_) => GabrielaAppointmentDetails(
                    appointment: GabrielaAppointment(
                      startTime: '10:00',
                      endTime: '11:00',
                      clientName: 'Cliente teste',
                      clientFullName: 'Cliente teste',
                      petName: 'Pet teste',
                      service: names.first,
                      services: names.take(count).toList(),
                      serviceDescription: 'Observação registrada.',
                      species: 'Cachorro',
                      sex: 'Macho',
                      address: 'Endereço de teste',
                    ),
                  ),
                ),
                child: const Text('Abrir'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();
      var top = 0.0;
      for (final name in names.take(count)) {
        final text = find.text(name);
        expect(text, findsOneWidget);
        expect(tester.widget<Text>(text).maxLines, isNull);
        expect(tester.getTopLeft(text).dy, greaterThan(top));
        top = tester.getTopLeft(text).dy;
      }
      final address = find.text('Endereço de teste');
      await tester.ensureVisible(address);
      await tester.pumpAndSettle();
      expect(address.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('editor mantém os campos e salva com teclado em duas alturas', (
    tester,
  ) async {
    final storage = EditPetTestStorage();
    await tester.runAsync(() => VetRepository.initialize(storage: storage));
    addTearDown(tester.view.resetViewInsets);
    for (final (size, inset) in [
      (const Size(390, 500), 245.0),
      (const Size(320, 640), 320.0),
    ]) {
      tester.view.resetViewInsets();
      setViewport(tester, size);
      final newName = 'Pet atualizado ${size.width.toInt()}';
      final pet = VetRepository.pets.first;
      await openPetEditor(tester, pet.id);
      final name = field(startsWith: 'Nome do ');
      await tester.ensureVisible(name);
      await tester.enterText(name, newName);
      final editable = find.descendant(
        of: name,
        matching: find.byType(EditableText),
      );
      final focus = tester.widget<EditableText>(editable).focusNode;
      tester.view.viewInsets = FakeViewPadding(bottom: inset);
      await tester.pumpAndSettle();
      expect(focus.hasFocus, isTrue);
      expect(name.hitTestable(), findsOneWidget);
      expect(find.text(newName), findsOneWidget);

      for (final (label, value) in [
        ('Peso', '5.25'),
        (size.width >= 334 ? 'Data de Nascimento' : 'Nascimento', '03/04/2021'),
        ('Raça', 'Raça de teste'),
      ]) {
        final input = field(startsWith: label);
        await tester.ensureVisible(input);
        await tester.pumpAndSettle();
        expect(input.hitTestable(), findsOneWidget);
        await tester.enterText(input, value);
        await tester.pumpAndSettle();
      }

      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      expect(find.text(newName), findsOneWidget);
      tester.view.viewInsets = FakeViewPadding(bottom: inset);
      await tester.pumpAndSettle();
      final target = find.byKey(const ValueKey('pet-edit-save-target'));
      final save = size.width >= 334
          ? find.descendant(of: target, matching: find.byType(InkWell)).first
          : find.widgetWithText(ElevatedButton, 'Salvar');
      await tester.ensureVisible(save);
      await tester.pumpAndSettle();
      expect(save.hitTestable(), findsOneWidget);
      await tester.tap(save);
      await tester.pump();
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();
      expect(
        storage.snapshot,
        isNotNull,
        reason: 'A fila deve persistir a edição',
      );
      expect(VetRepository.savingChanges.value, isFalse);

      final updated = VetRepository.petById(pet.id)!;
      expect(updated.name, newName, reason: 'Salvar deve atualizar o modelo');
      expect(find.byType(Dialog), findsNothing);
      final stored = storage.snapshot!.pets.singleWhere((p) => p.id == pet.id);
      expect(stored.name, newName);
      expect(stored.weightKg, 5.25);
      expect(stored.birthDate, DateTime(2021, 4, 3));
      expect(stored.breed, 'Raça de teste');
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('cancelar a edição após corrigir foco mantém o pet', (
    tester,
  ) async {
    setViewport(tester, const Size(390, 500));
    addTearDown(tester.view.resetViewInsets);
    final pet = VetRepository.pets.first;
    await openPetEditor(tester, pet.id);
    tester.view.viewInsets = const FakeViewPadding(bottom: 220);
    await tester.pumpAndSettle();
    final weight = field(startsWith: 'Peso');
    await tester.ensureVisible(weight);
    await tester.enterText(weight, 'inválido');
    final save = editAction('save');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text('Peso inválido (kg)'), findsOneWidget);
    expect(find.byType(Dialog), findsOneWidget);
    final cancel = editAction('cancel');
    await tester.ensureVisible(cancel);
    await tester.tap(cancel);
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);
    expect(VetRepository.petById(pet.id), same(pet));
  });

  for (final size in const [
    Size(320, 640),
    Size(360, 800),
    Size(390, 844),
    Size(390, 500),
    Size(412, 915),
    Size(800, 900),
    Size(1280, 800),
    Size(1543, 900),
  ]) {
    testWidgets(
      'Pet, Vacinação, Agenda e Endereços em $size com texto a 150%',
      (tester) async {
        setViewport(tester, size);
        final platform = tester.binding.platformDispatcher;
        platform.textScaleFactorTestValue = 1.5;
        addTearDown(platform.clearTextScaleFactorTestValue);
        final pet = VetRepository.pets.first;
        final screens = <(Widget, String)>[
          (DetalhesPetPage(pet: pet), 'Nova Consulta'),
          (VacinacaoPage(pet: pet), 'Adicionar'),
          (AddressesPage(), 'Novo Endereço'),
          (AgendaScreen(initialDate: DateTime(2026, 12, 2)), 'Nova Consulta'),
        ];
        for (final (screen, action) in screens) {
          await tester.pumpWidget(MaterialApp(key: UniqueKey(), home: screen));
          await tester.pumpAndSettle();
          await tester.ensureVisible(find.text(action));
          await tester.pumpAndSettle();
          expect(find.text(action).hitTestable(), findsOneWidget);
          expect(
            find.byType(VetBottomNav),
            screen is AddressesPage ? findsNothing : findsOneWidget,
          );
          if (screen is AgendaScreen && size.width < 900) {
            final calendar = find.byKey(const ValueKey('vet-calendar'));
            expect(tester.getCenter(calendar).dx, closeTo(size.width / 2, 1));
          }
          if (screen is DetalhesPetPage) {
            await tester.ensureVisible(find.text('Detalhes'));
            await tester.tap(find.text('Detalhes'));
            await tester.pumpAndSettle();
            expect(find.text('Editar Pet').hitTestable(), findsOneWidget);
            expect(find.text('Excluir Pet').hitTestable(), findsOneWidget);
            expect(find.text('Saúde'), findsNothing);
          }
          expect(
            tester.takeException(),
            isNull,
            reason: screen.runtimeType.toString(),
          );
        }
      },
    );
  }
}

void setViewport(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Finder editAction(String name) => find
    .descendant(
      of: find.byKey(ValueKey('pet-edit-$name-target')),
      matching: find.byType(InkWell),
    )
    .first;

Finder field({required String startsWith}) => find.descendant(
  of: find.byWidgetPredicate(
    (w) => w is VHField && w.label.startsWith(startsWith),
  ),
  matching: find.byType(TextFormField),
);

Future<void> openPetEditor(WidgetTester tester, String id) async {
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('pt', 'BR')],
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => showDialog<PetModel>(
              context: context,
              builder: (_) =>
                  EditarPetPage(pet: VetRepository.petById(id)!, modal: true),
            ),
            child: const Text('Editar'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Editar'));
  await tester.pumpAndSettle();
  expect(find.byTooltip('Trocar de tela'), findsNothing);
}
