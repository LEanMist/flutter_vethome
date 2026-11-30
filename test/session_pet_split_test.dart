import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_vethome/data/pet_repository.dart';
import 'package:flutter_vethome/data/session.dart';
import 'package:flutter_vethome/data/vet_repository.dart';

void main() {
  tearDown(() {
    Session.resetLocalClient();
    PetRepository.resetToDemo();
  });

  test('VetRepository e Session compartilham os dados do cliente', () {
    VetRepository.clientName = 'Maria';
    expect(Session.clientName, 'Maria');

    Session.clientEmail = 'maria@example.com';
    expect(VetRepository.clientEmail, 'maria@example.com');
  });

  test('VetRepository e PetRepository compartilham a lista de pets', () {
    expect(identical(VetRepository.pets, PetRepository.pets), isTrue);
    expect(VetRepository.petById('pet-demo-1')?.name, 'Fernando');
    expect(PetRepository.petById('pet-demo-2')?.name, 'Kelly');
  });

  test('seleção de pet é guardada por ID nos dois lados', () {
    VetRepository.selectedPetId = 'pet-demo-2';
    expect(PetRepository.selectedPet?.name, 'Kelly');
    expect(VetRepository.selectedPetIndex, 1);

    PetRepository.selectedPetIndex = 0;
    expect(VetRepository.selectedPetId, 'pet-demo-1');
  });

  test('conflito de identidade do perfil local', () {
    Session.clientEmail = 'maria@example.com';
    expect(
      Session.hasLocalClientIdentityConflict(email: 'outra@example.com'),
      isTrue,
    );
    expect(
      VetRepository.hasLocalClientIdentityConflict(
        email: 'MARIA@example.com',
      ),
      isFalse,
    );
  });

  test('resetLocalClient preserva o CPF do login', () {
    Session.clientCpf = '12345678900';
    Session.clientName = 'Outra pessoa';
    Session.resetLocalClient();
    expect(Session.clientName, Session.defaultClientName);
    expect(Session.clientCpf, '12345678900');
    Session.clientCpf = '';
  });
}
