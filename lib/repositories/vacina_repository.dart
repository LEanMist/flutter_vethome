import 'package:flutter_vethome/models/vacina.dart';

abstract class VacinaRepository {
  List<VacinaRegistrada> findByPet(String usuarioId, String petId);
  void save(VacinaRegistrada vacina);
  void delete(String usuarioId, String petId, String servicoId);

  Future<List<VacinaRegistrada>> carregarPet(String usuarioId, String petId) async =>
      findByPet(usuarioId, petId);
  Future<void> salvarPersistido(VacinaRegistrada vacina) async => save(vacina);
  Future<void> excluirPersistido(String usuarioId, String petId, String servicoId) async =>
      delete(usuarioId, petId, servicoId);
}

class InMemoryVacinaRepository extends VacinaRepository {
  static final instance = InMemoryVacinaRepository();
  final Map<(String, String, String), VacinaRegistrada> _vacinas = {};

  @override
  List<VacinaRegistrada> findByPet(String usuarioId, String petId) =>
      List.unmodifiable(_vacinas.values.where(
        (vacina) => vacina.usuarioId == usuarioId && vacina.petId == petId,
      ));

  @override
  void save(VacinaRegistrada vacina) {
    if (vacina.usuarioId.isEmpty || vacina.petId.isEmpty || vacina.servicoId.isEmpty) {
      throw ArgumentError('Vacina precisa de usuário, pet e serviço.');
    }
    _vacinas[(vacina.usuarioId, vacina.petId, vacina.servicoId)] = vacina;
  }

  @override
  void delete(String usuarioId, String petId, String servicoId) {
    _vacinas.remove((usuarioId, petId, servicoId));
  }
}
