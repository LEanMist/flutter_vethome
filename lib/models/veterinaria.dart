import 'package:flutter_vethome/models/usuario.dart';

class Veterinaria {
  const Veterinaria({
    required this.id,
    required this.nome,
    required this.email,
    required this.dataNascimento,
    required this.genero,
    required this.telefone,
    this.fotoPerfilPath,
    this.versao = 0,
  });

  final String id;
  final String nome;
  final String email;
  final DateTime? dataNascimento;
  final GeneroUsuario? genero;
  final String telefone;
  final String? fotoPerfilPath;
  final int versao;

  Veterinaria copyWith({
    String? nome,
    DateTime? dataNascimento,
    String? fotoPerfilPath,
  }) => Veterinaria(
    id: id,
    nome: nome ?? this.nome,
    email: email,
    dataNascimento: dataNascimento ?? this.dataNascimento,
    genero: genero,
    telefone: telefone,
    fotoPerfilPath: fotoPerfilPath ?? this.fotoPerfilPath,
    versao: versao,
  );
}
