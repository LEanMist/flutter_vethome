import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_vethome/data/local/local_persistence.dart';
import 'package:flutter_vethome/data/local/local_state_mapper.dart';
import 'package:flutter_vethome/data/pet_repository.dart';
import 'package:flutter_vethome/data/session.dart';
import 'package:flutter_vethome/data/vet_repository.dart';

void main() {
  tearDown(() {
    LocalStateMapper.reset();
    Session.clientCpf = '';
  });

  group('LocalStateMapper', () {
    test('capture e restore devolvem o estado em memória', () {
      Session.clientName = 'Maria';
      Session.clientPhone = '11999999999';
      final snapshot = LocalStateMapper.capture();

      Session.clientName = 'Outra pessoa';
      Session.clientPhone = '';
      PetRepository.pets.clear();

      LocalStateMapper.restore(snapshot);

      expect(Session.clientName, 'Maria');
      expect(Session.clientPhone, '11999999999');
      expect(PetRepository.pets, hasLength(snapshot.pets.length));
    });

    test('applyLoaded(null) volta ao padrão de demonstração', () {
      Session.clientName = 'Maria';
      PetRepository.pets.clear();

      LocalStateMapper.applyLoaded(null);

      expect(Session.clientName, Session.defaultClientName);
      expect(PetRepository.pets, hasLength(PetRepository.demoPets().length));
      expect(PetRepository.selectedPetId, isNull);
    });

    test('reset preserva o CPF do login', () {
      Session.clientCpf = '12345678900';
      Session.clientName = 'Maria';

      LocalStateMapper.reset();

      expect(Session.clientName, Session.defaultClientName);
      expect(Session.clientCpf, '12345678900');
    });
  });

  group('VetRepository repassa para a persistência', () {
    test('estado e erros vêm do LocalPersistence', () {
      expect(
        VetRepository.persistenceStatus,
        LocalPersistence.persistenceStatus,
      );
      expect(
        VetRepository.persistenceBlocked,
        LocalPersistence.persistenceBlocked,
      );
      expect(
        identical(VetRepository.unsavedChanges, LocalPersistence.unsavedChanges),
        isTrue,
      );

      final erro = StateError('falha');
      VetRepository.lastPersistenceError = erro;
      expect(LocalPersistence.lastPersistenceError, same(erro));
      VetRepository.lastPersistenceError = null;
    });

    test('endereços ficam na Session', () {
      expect(identical(VetRepository.addresses, Session.addresses), isTrue);
    });

    test('as exceções continuam acessíveis pelo vet_repository', () {
      expect(
        const PersistenceBlockedException().toString(),
        contains('protegido'),
      );
      expect(
        const PersistenceClearingException().toString(),
        contains('exclusão'),
      );
      expect(const LocalProfileConflictException(), isA<Exception>());
    });
  });
}
