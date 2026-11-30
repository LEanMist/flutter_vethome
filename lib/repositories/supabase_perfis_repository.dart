import 'package:flutter_vethome/models/pet.dart';
import 'package:flutter_vethome/models/usuario.dart';
import 'package:flutter_vethome/models/vacina.dart';
import 'package:flutter_vethome/models/veterinaria.dart';
import 'package:flutter_vethome/repositories/pet_repository.dart';
import 'package:flutter_vethome/repositories/usuario_repository.dart';
import 'package:flutter_vethome/repositories/vacina_repository.dart';
import 'package:flutter_vethome/repositories/veterinaria_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

String _data(DateTime data) =>
    '${data.year.toString().padLeft(4, '0')}-'
    '${data.month.toString().padLeft(2, '0')}-'
    '${data.day.toString().padLeft(2, '0')}';

DateTime? _dataOpcional(Object? valor) =>
    valor == null ? null : DateTime.parse(valor as String);

String _usuarioAtual(SupabaseClient client) {
  final id = client.auth.currentUser?.id;
  if (id == null) throw StateError('É necessário entrar na conta.');
  return id;
}

Future<Map<String, dynamic>> _alteracaoVersionada(
  Future<Map<String, dynamic>> requisicao,
) async {
  try {
    return await requisicao;
  } on PostgrestException catch (error) {
    if (error.code == 'PGRST116') {
      throw StateError(
        'Os dados foram alterados ou não estão mais disponíveis. Atualize e tente novamente.',
      );
    }
    rethrow;
  }
}

class SupabaseUsuarioRepository extends UsuarioRepository {
  SupabaseUsuarioRepository(this.client, {this.veterinaria = false});

  final SupabaseClient client;
  final bool veterinaria;
  final Map<String, Usuario> _usuarios = {};
  int _versaoAtualizacao = 0;

  Usuario _doBanco(Map<String, dynamic> row, String email) => Usuario(
    id: row['id'] as String,
    versao: row['versao'] as int,
    nome: row['nome'] as String,
    dataNascimento: _dataOpcional(row['data_nascimento']),
    genero: row['genero'] == null
        ? null
        : GeneroUsuario.values.byName(row['genero'] as String),
    cpf: row['cpf'] as String,
    telefone: row['telefone'] as String,
    cep: row['cep'] as String,
    endereco: row['endereco'] as String,
    numero: row['numero'] as String,
    complemento: row['complemento'] as String,
    cidade: row['cidade'] as String,
    email: email,
    nomeEnderecoPrincipal: row['nome_endereco_principal'] as String,
    fotoPerfilPath: row['foto_perfil_path'] as String?,
    enderecosAdicionais: (row['enderecos_adicionais'] as List<dynamic>)
        .map((item) {
          final endereco = item as Map<String, dynamic>;
          return EnderecoUsuario(
            nome: endereco['nome'] as String,
            cep: endereco['cep'] as String,
            logradouro: endereco['logradouro'] as String,
            numero: endereco['numero'] as String,
            complemento: endereco['complemento'] as String,
            cidade: endereco['cidade'] as String,
          );
        })
        .toList(),
  );

  Map<String, dynamic> _paraBanco(Usuario usuario, String id) => {
    'id': id,
    'nome': usuario.nome.trim(),
    'data_nascimento': _data(usuario.dataNascimento!),
    'genero': usuario.genero!.name,
    'cpf': Usuario.normalizeCpf(usuario.cpf),
    'telefone': usuario.telefone,
    'cep': usuario.cep,
    'endereco': usuario.endereco,
    'numero': usuario.numero,
    'complemento': usuario.complemento,
    'cidade': usuario.cidade,
    'nome_endereco_principal': usuario.nomeEnderecoPrincipal,
    'foto_perfil_path': usuario.fotoPerfilPath,
    'enderecos_adicionais': [
      for (final endereco in usuario.enderecosAdicionais)
        {
          'nome': endereco.nome,
          'cep': endereco.cep,
          'logradouro': endereco.logradouro,
          'numero': endereco.numero,
          'complemento': endereco.complemento,
          'cidade': endereco.cidade,
        },
    ],
  };

  @override
  Future<void> atualizar() async {
    final versaoAtualizacao = ++_versaoAtualizacao;
    final id = _usuarioAtual(client);
    if (veterinaria) {
      _usuarios.clear();
      return;
    }
    final email = client.auth.currentUser?.email;
    if (email == null) throw StateError('E-mail da conta não encontrado.');
    final row = await client.from('usuarios').select().eq('id', id).maybeSingle();
    if (versaoAtualizacao != _versaoAtualizacao) return;
    _usuarios.clear();
    if (row != null) _usuarios[id] = _doBanco(row, email);
  }

  @override
  Future<Usuario?> carregarDadosAgendamento(String id) async {
    if (!veterinaria) {
      await atualizar();
      return findById(id);
    }
    final resultado = await client.rpc(
      'dados_usuario_agendamento',
      params: {'p_usuario_id': id},
    ) as List<dynamic>;
    if (resultado.isEmpty) return null;
    final row = resultado.single as Map<String, dynamic>;
    final usuario = Usuario(
      id: row['id'] as String,
      nome: row['nome'] as String,
      telefone: row['telefone'] as String,
      email: row['email'] as String,
      dataNascimento: null,
      genero: null,
      cpf: '',
      cep: '',
      endereco: '',
      numero: '',
      complemento: '',
      cidade: '',
    );
    _usuarios[id] = usuario;
    return usuario;
  }

  @override
  Future<void> salvarPersistido(Usuario usuario, {String? senha}) async {
    final id = _usuarioAtual(client);
    if (veterinaria || (usuario.id != null && usuario.id != id)) {
      throw StateError('Não é possível alterar este usuário.');
    }
    if (senha != null) {
      throw StateError('A senha deve ser cadastrada no Supabase Auth.');
    }
    final email = client.auth.currentUser?.email;
    if (email == null ||
        Usuario.normalizeEmail(email) != Usuario.normalizeEmail(usuario.email)) {
      throw StateError('O e-mail deve corresponder à conta autenticada.');
    }
    final erros = usuario.validar(
      exigirEndereco: !_usuarios.containsKey(id) || usuario.temEnderecoPrincipal,
    );
    if (erros.isNotEmpty) throw ArgumentError(erros.values.join('; '));
    final valores = _paraBanco(usuario, id);
    late final Map<String, dynamic> row;
    if (usuario.id == null) {
      try {
        row = await client.from('usuarios').insert(valores).select().single();
      } on Exception catch (error, stackTrace) {
        final existente = await client
            .from('usuarios')
            .select()
            .eq('id', id)
            .maybeSingle();
        if (existente == null) {
          Error.throwWithStackTrace(error, stackTrace);
        }
        row = existente;
      }
    } else {
      row = await _alteracaoVersionada(
            client.from('usuarios').update(valores..remove('id'))
                .eq('id', id).eq('versao', usuario.versao).select().single(),
          );
    }
    _versaoAtualizacao++;
    _usuarios[id] = _doBanco(row, email);
  }

  @override
  List<Usuario> findAll() => List.unmodifiable(_usuarios.values);
  @override
  Usuario? findById(String id) => _usuarios[id];
  @override
  Usuario? findByEmail(String email) => _usuarios.values
      .where((u) => Usuario.normalizeEmail(u.email) == Usuario.normalizeEmail(email))
      .firstOrNull;
  @override
  Usuario? findByNome(String nome) => _usuarios.values
      .where((u) => u.nome.trim().toLowerCase() == nome.trim().toLowerCase())
      .firstOrNull;
  @override
  Usuario? findByCpf(String cpf) => _usuarios.values
      .where((u) => Usuario.normalizeCpf(u.cpf) == Usuario.normalizeCpf(cpf))
      .firstOrNull;
  @override
  Usuario? autenticar(String email, String senha) =>
      throw UnsupportedError('Use o Supabase Auth para entrar.');
  @override
  void save(Usuario usuario, {String? senha}) =>
      throw UnsupportedError('Use salvarPersistido e aguarde a gravação.');
}

class SupabasePetRepository extends PetRepository {
  SupabasePetRepository(this.client);
  final SupabaseClient client;
  final Map<String, Pet> _pets = {};
  final Map<String, Pet> _arquivados = {};
  int _versaoAtualizacao = 0;

  Pet _doBanco(Map<String, dynamic> row) => Pet(
    id: row['id'] as String,
    versao: row['versao'] as int,
    usuarioId: row['usuario_id'] as String,
    tipo: PetType.values.byName(row['tipo'] as String),
    nome: row['nome'] as String,
    genero: PetGenero.values.byName(row['genero'] as String),
    peso: (row['peso'] as num).toDouble(),
    dataNascimento: DateTime.parse(row['data_nascimento'] as String),
    raca: row['raca'] as String,
    fotoPerfilPath: row['foto_perfil_path'] as String?,
  );

  @override
  Future<void> atualizar() async {
    final versaoAtualizacao = ++_versaoAtualizacao;
    _usuarioAtual(client);
    final ativos = <String, Pet>{};
    final arquivados = <String, Pet>{};
    const tamanho = 500;
    String? ultimoId;
    while (true) {
      var query = client.from('pets').select();
      if (ultimoId != null) query = query.gt('id', ultimoId);
      final rows = await query.order('id').limit(tamanho);
      for (final row in rows) {
        final pet = _doBanco(row);
        (row['arquivado_em'] == null ? ativos : arquivados)[pet.id!] = pet;
      }
      if (rows.length < tamanho) break;
      ultimoId = rows.last['id'] as String;
    }
    if (versaoAtualizacao != _versaoAtualizacao) return;
    _pets
      ..clear()
      ..addAll(ativos);
    _arquivados
      ..clear()
      ..addAll(arquivados);
  }

  @override
  Future<void> salvarPersistido(Pet pet) async {
    if (pet.usuarioId != _usuarioAtual(client)) {
      throw StateError('Não é possível alterar este pet.');
    }
    if (pet.errors.isNotEmpty) throw ArgumentError(pet.errors.join('; '));
    final valores = {
      'usuario_id': pet.usuarioId,
      'tipo': pet.tipo.name,
      'nome': pet.nome.trim(),
      'genero': pet.genero.name,
      'peso': pet.peso,
      'data_nascimento': _data(pet.dataNascimento),
      'raca': pet.raca,
      'foto_perfil_path': pet.fotoPerfilPath,
    };
    final row = pet.id == null
        ? await client.from('pets').insert(valores).select().single()
        : await _alteracaoVersionada(
            client.from('pets')
                .update(valores..remove('usuario_id'))
                .eq('id', pet.id!)
                .eq('usuario_id', pet.usuarioId)
                .eq('versao', pet.versao)
                .select()
                .single(),
          );
    final salvo = _doBanco(row);
    _versaoAtualizacao++;
    _pets[salvo.id!] = salvo;
  }

  @override
  Future<void> excluirPersistido(String id, String usuarioId) async {
    if (usuarioId != _usuarioAtual(client)) {
      throw StateError('Não é possível excluir este pet.');
    }
    await client.rpc('arquivar_pet', params: {'p_id': id});
    _versaoAtualizacao++;
    final pet = _pets.remove(id);
    if (pet != null) _arquivados[id] = pet;
  }

  @override
  List<Pet> findAll() => List.unmodifiable(_pets.values);
  @override
  List<Pet> findByUsuarioId(String usuarioId) =>
      List.unmodifiable(_pets.values.where((pet) => pet.usuarioId == usuarioId));
  @override
  Pet? findById(String id) => _pets[id];
  @override
  Pet? findArchivedById(String id) => _arquivados[id];
  @override
  void save(Pet pet) =>
      throw UnsupportedError('Use salvarPersistido e aguarde a gravação.');
  @override
  void delete(String id, String usuarioId) =>
      throw UnsupportedError('Use excluirPersistido e aguarde a gravação.');
}

class SupabaseVeterinariaRepository extends VeterinariaRepository {
  SupabaseVeterinariaRepository(this.client);
  final SupabaseClient client;
  Veterinaria? _veterinaria;
  int _versaoAtualizacao = 0;

  Veterinaria _doBanco(Map<String, dynamic> row) => Veterinaria(
    id: row['id'] as String,
    versao: row['versao'] as int,
    nome: row['nome'] as String,
    email: client.auth.currentUser?.email ?? '',
    dataNascimento: _dataOpcional(row['data_nascimento']),
    genero: row['genero'] == null
        ? null
        : GeneroUsuario.values.byName(row['genero'] as String),
    telefone: row['telefone'] as String,
    fotoPerfilPath: row['foto_perfil_path'] as String?,
  );

  @override
  Future<void> atualizar() async {
    final versaoAtualizacao = ++_versaoAtualizacao;
    final id = _usuarioAtual(client);
    final row = await client.from('veterinarias').select().eq('id', id).single();
    if (versaoAtualizacao != _versaoAtualizacao) return;
    _veterinaria = _doBanco(row);
  }

  @override
  Future<void> salvarPersistido(Veterinaria veterinaria) async {
    if (veterinaria.id != _usuarioAtual(client)) {
      throw StateError('Não é possível alterar esta veterinária.');
    }
    if (veterinaria.nome.trim().length < 2) {
      throw ArgumentError('Informe um nome com pelo menos 2 caracteres.');
    }
    if (veterinaria.dataNascimento?.isAfter(DateTime.now()) == true) {
      throw ArgumentError('A data de nascimento não pode ser futura.');
    }
    final row = await _alteracaoVersionada(client.from('veterinarias').update({
      'nome': veterinaria.nome.trim(),
      'data_nascimento': veterinaria.dataNascimento == null
          ? null : _data(veterinaria.dataNascimento!),
      'foto_perfil_path': veterinaria.fotoPerfilPath,
    }).eq('id', veterinaria.id).eq('versao', veterinaria.versao).select().single());
    _versaoAtualizacao++;
    _veterinaria = _doBanco(row);
  }

  @override
  Veterinaria? findById(String id) =>
      _veterinaria?.id == id ? _veterinaria : null;
  @override
  bool correspondeEmail(String email) =>
      throw UnsupportedError('Use o Supabase Auth para entrar.');
  @override
  Veterinaria? autenticar(String email, String senha) =>
      throw UnsupportedError('Use o Supabase Auth para entrar.');
  @override
  void save(Veterinaria veterinaria) =>
      throw UnsupportedError('Use salvarPersistido e aguarde a gravação.');
}

class SupabaseVacinaRepository extends VacinaRepository {
  SupabaseVacinaRepository(this.client);
  final SupabaseClient client;

  @override
  Future<List<VacinaRegistrada>> carregarPet(String usuarioId, String petId) async {
    if (usuarioId != _usuarioAtual(client)) {
      throw StateError('Não é possível acessar estas vacinas.');
    }
    final rows = await client.from('vacinas').select()
        .eq('usuario_id', usuarioId).eq('pet_id', petId).order('servico_id');
    return rows.map((row) => VacinaRegistrada(
      usuarioId: row['usuario_id'] as String,
      petId: row['pet_id'] as String,
      servicoId: row['servico_id'] as String,
      aplicadaEm: _dataOpcional(row['aplicada_em']),
      proximaEm: _dataOpcional(row['proxima_em']),
      aplicacaoDaProxima: _dataOpcional(row['aplicacao_da_proxima']),
    )).toList();
  }

  @override
  Future<void> salvarPersistido(VacinaRegistrada vacina) async {
    if (vacina.usuarioId != _usuarioAtual(client) ||
        vacina.petId.isEmpty || vacina.servicoId.isEmpty) {
      throw StateError('Não é possível salvar esta vacina.');
    }
    await client.from('vacinas').upsert({
      'usuario_id': vacina.usuarioId,
      'pet_id': vacina.petId,
      'servico_id': vacina.servicoId,
      'aplicada_em': vacina.aplicadaEm == null ? null : _data(vacina.aplicadaEm!),
      'proxima_em': vacina.proximaEm == null ? null : _data(vacina.proximaEm!),
      'aplicacao_da_proxima': vacina.aplicacaoDaProxima == null
          ? null : _data(vacina.aplicacaoDaProxima!),
    });
  }

  @override
  Future<void> excluirPersistido(String usuarioId, String petId, String servicoId) async {
    if (usuarioId != _usuarioAtual(client)) {
      throw StateError('Não é possível excluir esta vacina.');
    }
    await client.from('vacinas').delete()
        .eq('usuario_id', usuarioId).eq('pet_id', petId).eq('servico_id', servicoId);
  }

  @override
  List<VacinaRegistrada> findByPet(String usuarioId, String petId) =>
      throw UnsupportedError('Use carregarPet.');
  @override
  void save(VacinaRegistrada vacina) =>
      throw UnsupportedError('Use salvarPersistido e aguarde a gravação.');
  @override
  void delete(String usuarioId, String petId, String servicoId) =>
      throw UnsupportedError('Use excluirPersistido e aguarde a gravação.');
}
