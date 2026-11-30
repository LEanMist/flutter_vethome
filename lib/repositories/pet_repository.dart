import '../models/pet.dart';

abstract class PetRepository {
  List<Pet> findAll();
  List<Pet> findByUsuarioId(String usuarioId);
  Pet? findById(String id);
  Pet? findArchivedById(String id);
  void save(Pet pet);
  void delete(String id, String usuarioId);

  Future<void> atualizar() async {}
  Future<void> salvarPersistido(Pet pet) async => save(pet);
  Future<void> excluirPersistido(String id, String usuarioId) async =>
      delete(id, usuarioId);
}

class InMemoryPetRepository extends PetRepository {
  InMemoryPetRepository();
  static final InMemoryPetRepository instance = InMemoryPetRepository();

  final Map<String, Pet> _pets = <String, Pet>{};
  final Map<String, Pet> _arquivados = <String, Pet>{};

  @override
  List<Pet> findAll() => List<Pet>.unmodifiable(_pets.values);

  @override
  List<Pet> findByUsuarioId(String usuarioId) => List<Pet>.unmodifiable(
    _pets.values.where((pet) => pet.usuarioId == usuarioId),
  );

  @override
  Pet? findById(String id) => _pets[id];

  @override
  Pet? findArchivedById(String id) => _arquivados[id];

  @override
  void delete(String id, String usuarioId) {
    final pet = _pets[id];
    if (pet == null || pet.usuarioId != usuarioId) {
      throw StateError('Não foi possível encontrar o pet selecionado.');
    }
    _arquivados[id] = pet;
    _pets.remove(id);
  }

  @override
  void save(Pet pet) {
    if (pet.errors.isNotEmpty) {
      throw ArgumentError('Pet inválido: ${pet.errors.join('; ')}');
    }
    if (pet.id != null && _arquivados.containsKey(pet.id)) {
      throw StateError('Não é possível alterar um pet excluído.');
    }
    final existente = pet.id == null ? null : _pets[pet.id];
    if (existente != null && existente.usuarioId != pet.usuarioId) {
      throw ArgumentError('Não é possível alterar o usuário do pet.');
    }

    final id = pet.id ?? 'pet-${DateTime.now().microsecondsSinceEpoch}-${_pets.length + _arquivados.length}';
    _pets[id] = pet.copyWith(id: id);
  }
}
