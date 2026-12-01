import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_vethome/core/utils/form_fields.dart';
import 'package:flutter_vethome/data/gabriela_demo_chat.dart';
import 'package:flutter_vethome/data/local_storage.dart';
import 'package:flutter_vethome/data/vet_repository.dart';
import 'package:flutter_vethome/models/vet_models.dart';
import 'package:flutter_vethome/models/pet_model.dart';
import 'package:flutter_vethome/pages/gabriela/gabriela_messages_tab.dart';
import 'package:flutter_vethome/screens/pets.dart' show EscolhaPetScreen;
import 'package:flutter_vethome/theme/vet_colors.dart';
import 'package:flutter_vethome/widgets.dart';
import 'package:flutter_vethome/widgets/pet_form.dart';
import 'package:flutter_vethome/widgets/pets/pet_avatar.dart';
import 'package:flutter_vethome/widgets/selected_date_badge.dart';

class _MemoryStorage extends LocalStorage {
  @override
  Future<LocalLoadResult> load() async => const LocalLoadResult.empty();

  @override
  Future<void> save(LocalState state) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('catálogo encontra prefixos, trechos e valores acentuados', () {
    final dogs = breedsFor('Cão');
    final cats = breedsFor('Gato');
    final byB = matchingSuggestions(dogs, 'B').toList();
    expect(
      byB,
      containsAll(['Beagle', 'Bulldog Francês', 'Labrador Retriever']),
    );
    expect(byB.indexOf('Beagle'), lessThan(byB.indexOf('Labrador Retriever')));
    expect(matchingSuggestions(dogs, 'PASTOR ALEMAO'), ['Pastor Alemão']);
    expect(matchingSuggestions(cats, 'siam'), ['Siamês']);
    expect(matchingSuggestions(cats, 'beagle'), isEmpty);
    expect(matchingSuggestions(cats, 'srd'), ['Sem raça definida (SRD)']);
    expect(matchingSuggestions(cats, 'raça livre'), isEmpty);
  });

  testWidgets('edição oferece raças com teclado aberto e salva texto livre', (
    tester,
  ) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(390, 500)
      ..viewInsets = const FakeViewPadding(bottom: 245);
    addTearDown(tester.view.reset);
    final pet = PetModel(
      name: 'Gato de teste',
      species: 'Gato',
      sex: 'Macho',
      breed: 'Raça antiga personalizada',
      weightKg: 4,
      birthDate: DateTime(2021),
      description: '',
      imagePath: '',
    );
    PetFormValue? saved;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PetForm(
            title: 'Editar pet',
            pet: pet,
            modal: true,
            onCancel: () {},
            onSaved: (value) => saved = value,
          ),
        ),
      ),
    );
    final field = find.descendant(
      of: find.byWidgetPredicate(
        (widget) => widget is VHField && widget.label == 'Raça',
      ),
      matching: find.byType(TextFormField),
    );
    expect(tester.widget<TextFormField>(field).controller!.text, pet.breed);
    await tester.ensureVisible(field);
    await tester.enterText(field, 'siames');
    await tester.pumpAndSettle();
    final choice = find.text('Siamês');
    expect(choice, findsOneWidget);
    final options = find.byKey(const ValueKey('field-suggestions'));
    expect(options, findsOneWidget);
    expect(
      choice.hitTestable(),
      findsOneWidget,
      reason:
          'Campo ${tester.getRect(field)}. Sugestão ${tester.getRect(choice)}. Menu ${tester.getRect(options)}.',
    );
    expect(tester.getRect(choice).bottom, lessThanOrEqualTo(255));
    await tester.tap(choice);
    await tester.pumpAndSettle();
    expect(tester.widget<TextFormField>(field).controller!.text, 'Siamês');

    await tester.enterText(field, 'Raça informada pelo tutor');
    await tester.pumpAndSettle();
    final save = find.byKey(const ValueKey('pet-edit-save-target'));
    await tester.ensureVisible(save);
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(saved?.breed, 'Raça informada pelo tutor');
    expect(tester.takeException(), isNull);
  });

  testWidgets('modal usa ícones de cão e gato mesmo com foto cadastrada', (
    tester,
  ) async {
    await VetRepository.initialize(storage: _MemoryStorage());
    final existingPets = List.of(VetRepository.pets);
    final previousId = VetRepository.selectedPetId;
    VetRepository.pets.clear();
    addTearDown(() {
      VetRepository.pets
        ..clear()
        ..addAll(existingPets);
      VetRepository.selectedPetId = previousId;
    });
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    const photo =
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8'
        '/x8AAwMCAO+jXnUAAAAASUVORK5CYII=';
    final dog = VetRepository.addPet(
      name: 'Cão fotografado',
      species: 'Cachorro',
      sex: 'Macho',
      weightKg: 4,
      birthDate: DateTime(2021),
      breed: 'Sem raça definida (SRD)',
      photoBase64: photo,
    );
    final cat = VetRepository.addPet(
      name: 'Gata sem foto',
      species: 'Gato',
      sex: 'Fêmea',
      weightKg: 4,
      birthDate: DateTime(2021),
      breed: 'Sem raça definida (SRD)',
    );

    await tester.pumpWidget(
      const MaterialApp(home: EscolhaPetScreen(compact: true)),
    );
    await tester.pumpAndSettle();
    for (final pet in [dog, cat]) {
      final card = find.byKey(ValueKey('pet-choice-${pet.id}'));
      final avatar = tester.widget<PetAvatar>(
        find.descendant(of: card, matching: find.byType(PetAvatar)),
      );
      expect(avatar.species, pet.species);
      expect(avatar.photoBase64, isNull);
      expect(avatar.image, isEmpty);
      expect(avatar.listSilhouette, isTrue);
      expect(avatar.silhouetteColor, Colors.white);
    }
    expect(VetRepository.petById(dog.id)?.photoBase64, photo);
    expect(tester.takeException(), isNull);
  });

  testWidgets('contadores circulares ficam acima do centro da conversa', (
    tester,
  ) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    final counts = [0, 1, 18, 105, ...List.filled(30, 0)];
    final conversations = [
      for (final (index, count) in counts.indexed)
        GabrielaConversation(
          id: '$index',
          name: 'Contato $index com nome bastante comprido',
          demoUnread: count,
          messages: [ChatMessage(text: 'Prévia longa ' * 12, fromClient: true)],
        ),
    ];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: GabrielaMessagesTab(conversations: conversations)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('chat-unread-0')), findsNothing);
    for (final (index, label) in [(1, '1'), (2, '18'), (3, '99+')]) {
      final badge = find.byKey(ValueKey('chat-unread-$index'));
      final name = find.text(conversations[index].name);
      final body = tester.getRect(name);
      final badgeRect = tester.getRect(badge);
      expect(badgeRect.height, badgeRect.width);
      expect(badgeRect.center.dy, lessThan(body.center.dy + 10));
      expect(badgeRect.left, greaterThan(body.right));
      expect(
        find.descendant(of: badge, matching: find.text(label)),
        findsOneWidget,
      );
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('indicador de data usa a superfície clara do Figma', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SelectedDateBadge(label: '5 · Terça-feira', scale: 1),
        ),
      ),
    );
    final badge = find.descendant(
      of: find.byType(SelectedDateBadge),
      matching: find.byType(Container),
    );
    final decoration =
        tester.widget<Container>(badge).decoration! as BoxDecoration;
    expect(decoration.color, VetColors.pinkOverlay50);
    expect(decoration.border?.top.color, VetColors.rose);
    expect(find.text('5 · Terça-feira'), findsOneWidget);
  });
}
