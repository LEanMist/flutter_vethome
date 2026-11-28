import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_vethome/data/vet_repository.dart';
import 'package:flutter_vethome/models/vet_models.dart';
import 'package:flutter_vethome/pages/detalhes_pet_page.dart';
import 'package:flutter_vethome/widgets.dart';

import 'support/edit_pet_test_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => VetRepository.initialize(storage: EditPetTestStorage()));

  testWidgets('Renomear pelo modal mantém o ID e o próximo agendamento', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final pet = VetRepository.addPet(
      name: 'Pet modal 4A',
      species: 'Gato',
      sex: 'Fêmea',
      weightKg: 4,
      birthDate: DateTime(2020, 4, 2),
      breed: 'SRD',
    );
    final appointment = Agendamento(
      data: DateTime.now().add(const Duration(days: 2)),
      tipo: 'Consulta Geral',
      veterinario: 'Exemplo',
      local: 'VetHome',
      status: StatusAgendamento.pendente,
    );
    VetRepository.addAgendamento(pet.id, appointment);
    VetRepository.selectedPetId = pet.id;
    await tester.pumpWidget(MaterialApp(home: DetalhesPetPage(pet: pet)));
    await tester.tap(find.text('Detalhes'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ElevatedButton, 'Editar Pet'));
    await tester.pumpAndSettle();
    final nameField = find.descendant(
      of: find.byWidgetPredicate(
        (w) => w is VHField && w.label.startsWith('Nome do '),
      ),
      matching: find.byType(TextFormField),
    );
    await tester.enterText(nameField, 'Pet modal renomeado 4A');
    await tester.scrollUntilVisible(
      find.text('Salvar'),
      100,
      scrollable: find
          .descendant(
            of: find.byType(Dialog),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    final saveAction = find
        .descendant(
          of: find.byKey(const ValueKey('pet-edit-save-target')),
          matching: find.byType(InkWell),
        )
        .first;
    expect(saveAction.hitTestable(), findsOneWidget);
    await tester.tap(saveAction);
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();
    expect(VetRepository.petById(pet.id)?.name, 'Pet modal renomeado 4A');
    expect(VetRepository.selectedPet?.id, pet.id);
    expect(VetRepository.agendamentos(pet.id), contains(appointment));
    expect(find.byType(Dialog), findsNothing);
    final back = find.byTooltip('Voltar').hitTestable();
    expect(back, findsOneWidget);
    await tester.tap(back);
    await tester.pumpAndSettle();
    expect(find.text('Histórico de atendimentos'), findsNothing);
    expect(find.text('Pet modal renomeado 4A'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
