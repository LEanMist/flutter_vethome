import 'package:flutter/foundation.dart';
import 'package:flutter_vethome/models/usuario.dart';
import 'package:flutter_vethome/models/veterinaria.dart';

abstract class VeterinariaRepository {
  bool correspondeEmail(String email);
  Veterinaria? autenticar(String email, String senha);
  Veterinaria? findById(String id);
  void save(Veterinaria veterinaria);

  Future<void> atualizar() async {}
  Future<void> salvarPersistido(Veterinaria veterinaria) async =>
      save(veterinaria);
}

class InMemoryVeterinariaRepository extends VeterinariaRepository {
  InMemoryVeterinariaRepository({
    required Veterinaria veterinaria,
    required String senha,
  }) : _veterinaria = veterinaria,
       _senha = senha {
    if (veterinaria.email.trim().isEmpty || senha.isEmpty) {
      throw ArgumentError('Informe e-mail e senha para a conta de demonstração.');
    }
  }

  static VeterinariaRepository? fromEnvironment() {
    const email = String.fromEnvironment('VET_DEMO_EMAIL');
    const senha = String.fromEnvironment('VET_DEMO_SENHA');
    if (!kDebugMode || email.isEmpty || senha.isEmpty) return null;
    return InMemoryVeterinariaRepository(
      veterinaria: const Veterinaria(
        id: 'veterinaria-demo',
        nome: 'Veterinária',
        email: email,
        dataNascimento: null,
        genero: null,
        telefone: '',
      ),
      senha: senha,
    );
  }

  static final VeterinariaRepository? instance = fromEnvironment();
  Veterinaria _veterinaria;
  final String _senha;

  @override
  bool correspondeEmail(String email) =>
      Usuario.normalizeEmail(email) == Usuario.normalizeEmail(_veterinaria.email);

  @override
  Veterinaria? autenticar(String email, String senha) =>
      correspondeEmail(email) && senha == _senha ? _veterinaria : null;

  @override
  Veterinaria? findById(String id) =>
      _veterinaria.id == id ? _veterinaria : null;

  @override
  void save(Veterinaria veterinaria) {
    if (veterinaria.id != _veterinaria.id ||
        veterinaria.email != _veterinaria.email) {
      throw StateError('Não foi possível identificar a veterinária.');
    }
    if (veterinaria.nome.trim().length < 2) {
      throw ArgumentError('Informe um nome com pelo menos 2 caracteres.');
    }
    if (veterinaria.dataNascimento?.isAfter(DateTime.now()) == true) {
      throw ArgumentError('A data de nascimento não pode ser futura.');
    }
    _veterinaria = veterinaria;
  }
}
