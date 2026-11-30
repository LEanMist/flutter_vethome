import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_vethome/models/usuario.dart';
import 'package:flutter_vethome/models/vacina.dart';
import 'package:flutter_vethome/repositories/supabase_perfis_repository.dart';
import 'package:flutter_vethome/services/perfil_foto_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _usuarioId = '00000000-0000-0000-0000-000000000001';
const _petId = '00000000-0000-0000-0000-000000000002';

Map<String, dynamic> _usuarioRow({String nome = 'Ana', int versao = 1}) => {
  'id': _usuarioId,
  'nome': nome,
  'versao': versao,
  'data_nascimento': '1990-05-20',
  'genero': 'feminino',
  'cpf': '52998224725',
  'telefone': '11999999999',
  'cep': '01001000',
  'endereco': 'Rua',
  'numero': '1',
  'complemento': '',
  'cidade': 'São Paulo',
  'nome_endereco_principal': 'Casa',
  'enderecos_adicionais': [
    {
      'nome': 'Outro', 'cep': '01001000', 'logradouro': 'Rua',
      'numero': '2', 'complemento': '', 'cidade': 'São Paulo',
    },
  ],
  'foto_perfil_path': null,
};

Map<String, dynamic> _petRow({int versao = 1, String? arquivado}) => {
  'id': _petId,
  'usuario_id': _usuarioId,
  'tipo': 'gato',
  'nome': 'Lua',
  'genero': 'femea',
  'peso': 4.5,
  'data_nascimento': '2020-01-01',
  'raca': 'Mista',
  'foto_perfil_path': null,
  'arquivado_em': arquivado,
  'versao': versao,
};

http.Response _json(http.Request request, Object? body, {int status = 200}) =>
    http.Response(
      jsonEncode(body), status, request: request,
      headers: {'content-type': 'application/json'},
    );

Future<SupabaseClient> _cliente(
  http.Response Function(http.Request) handler,
) async {
  final client = SupabaseClient(
    'https://example.test',
    'test-key',
    authOptions: const AuthClientOptions(autoRefreshToken: false),
    httpClient: MockClient((request) async {
      if (request.url.path == '/auth/v1/token') {
        return _json(request, {
          'access_token': 'token',
          'refresh_token': 'refresh',
          'token_type': 'bearer',
          'expires_in': 3600,
          'user': {
            'id': _usuarioId,
            'email': 'ana@example.test',
            'aud': 'authenticated',
            'app_metadata': <String, dynamic>{},
            'user_metadata': <String, dynamic>{},
            'created_at': '2026-01-01T00:00:00Z',
            'email_confirmed_at': '2026-01-01T00:00:00Z',
          },
        });
      }
      return handler(request);
    }),
  );
  await client.auth.signInWithPassword(
    email: 'ana@example.test',
    password: 'example',
  );
  return client;
}

void main() {
  test('recupera perfil já inserido após falha na resposta do cadastro', () async {
    final requisicoes = <http.Request>[];
    final client = await _cliente((request) {
      requisicoes.add(request);
      if (request.method == 'POST') {
        return _json(request, {
          'code': 'XX000',
          'message': 'Falha ao receber a resposta do cadastro.',
        }, status: 500);
      }
      return _json(request, _usuarioRow());
    });
    addTearDown(client.dispose);

    final repo = SupabaseUsuarioRepository(client);
    await repo.salvarPersistido(Usuario(
      nome: 'Ana',
      dataNascimento: DateTime(1990, 5, 20),
      genero: GeneroUsuario.feminino,
      cpf: '529.982.247-25',
      telefone: '11999999999',
      cep: '01001000',
      endereco: 'Rua',
      numero: '1',
      complemento: '',
      cidade: 'São Paulo',
      email: 'ana@example.test',
    ));

    expect(requisicoes.map((request) => request.method), ['POST', 'GET']);
    expect(repo.findById(_usuarioId)?.nome, 'Ana');
  });

  test('não trata conflito de CPF de outra conta como cadastro concluído', () async {
    final client = await _cliente((request) {
      if (request.method == 'POST') {
        return _json(request, {
          'code': '23505',
          'message':
              'duplicate key value violates unique constraint "usuarios_cpf_unico"',
          'details': 'Key (cpf)=(52998224725) already exists.',
        }, status: 409);
      }
      return _json(request, []);
    });
    addTearDown(client.dispose);

    final repo = SupabaseUsuarioRepository(client);
    await expectLater(
      repo.salvarPersistido(Usuario(
        nome: 'Ana',
        dataNascimento: DateTime(1990, 5, 20),
        genero: GeneroUsuario.feminino,
        cpf: '529.982.247-25',
        telefone: '11999999999',
        cep: '01001000',
        endereco: 'Rua',
        numero: '1',
        complemento: '',
        cidade: 'São Paulo',
        email: 'ana@example.test',
      )),
      throwsA(isA<PostgrestException>()),
    );
    expect(repo.findById(_usuarioId), isNull);
  });

  test('perfil é lido e atualização concorrente não substitui o estado confirmado', () async {
    var falhar = false;
    final requisicoes = <http.Request>[];
    final client = await _cliente((request) {
      requisicoes.add(request);
      if (request.method == 'GET') return _json(request, _usuarioRow());
      if (falhar) {
        return _json(request, {'code': 'PGRST116', 'message': 'Nenhuma linha'}, status: 406);
      }
      return _json(request, _usuarioRow(nome: 'Ana Nova', versao: 2));
    });
    addTearDown(client.dispose);
    final repo = SupabaseUsuarioRepository(client);
    await repo.atualizar();
    final original = repo.findById(_usuarioId)!;
    expect(original.enderecosAdicionais.single.nome, 'Outro');
    await repo.salvarPersistido(original.copyWith(nome: 'Ana Nova'));
    final patch = requisicoes.last;
    expect(patch.url.queryParameters['versao'], 'eq.1');
    expect(jsonDecode(patch.body)['cpf'], '52998224725');
    expect(jsonDecode(patch.body).containsKey('email'), false);
    expect(repo.findById(_usuarioId)!.versao, 2);
    falhar = true;
    await expectLater(
      repo.salvarPersistido(original.copyWith(nome: 'Desatualizado')),
      throwsStateError,
    );
    expect(repo.findById(_usuarioId)!.nome, 'Ana Nova');
  });

  test('pet somente muda após confirmação e exclusão usa função de arquivamento', () async {
    var falhar = true;
    final requisicoes = <http.Request>[];
    final client = await _cliente((request) {
      requisicoes.add(request);
      if (request.url.path.endsWith('/arquivar_pet')) {
        return _json(request, null);
      }
      if (request.method == 'GET') return _json(request, [_petRow()]);
      if (falhar) {
        return _json(request, {'code': 'PGRST116', 'message': 'Conflito'}, status: 406);
      }
      return _json(request, _petRow(versao: 2));
    });
    addTearDown(client.dispose);
    final repo = SupabasePetRepository(client);
    await repo.atualizar();
    final pet = repo.findById(_petId)!;
    await expectLater(
      repo.salvarPersistido(pet.copyWith(nome: 'Novo')),
      throwsStateError,
    );
    expect(repo.findById(_petId)!.nome, 'Lua');
    falhar = false;
    await repo.salvarPersistido(pet.copyWith(nome: 'Novo'));
    expect(requisicoes.last.url.queryParameters['versao'], 'eq.1');
    await repo.excluirPersistido(_petId, _usuarioId);
    expect(jsonDecode(requisicoes.last.body), {'p_id': _petId});
    expect(repo.findById(_petId), isNull);
    expect(repo.findArchivedById(_petId), isNotNull);
  });

  test('vacinas são consultadas e alteradas no banco para o usuário autenticado', () async {
    final requisicoes = <http.Request>[];
    final client = await _cliente((request) {
      requisicoes.add(request);
      if (request.method == 'GET') {
        return _json(request, [{
          'usuario_id': _usuarioId, 'pet_id': _petId, 'servico_id': 'v3',
          'aplicada_em': '2026-01-01', 'proxima_em': null,
          'aplicacao_da_proxima': null,
        }]);
      }
      return http.Response('', 204, request: request);
    });
    addTearDown(client.dispose);
    final repo = SupabaseVacinaRepository(client);
    final vacinas = await repo.carregarPet(_usuarioId, _petId);
    expect(vacinas.single.aplicadaEm, DateTime(2026, 1, 1));
    await repo.salvarPersistido(VacinaRegistrada(
      usuarioId: _usuarioId, petId: _petId, servicoId: 'v3',
      aplicadaEm: DateTime(2026, 1, 1),
    ));
    expect(jsonDecode(requisicoes.last.body)['aplicada_em'], '2026-01-01');
    await repo.excluirPersistido(_usuarioId, _petId, 'v3');
    expect(requisicoes.last.method, 'DELETE');
    await expectLater(repo.carregarPet('outro', _petId), throwsStateError);
  });

  test('fotos são enviadas somente para a pasta privada do dono', () async {
    final requisicoes = <http.Request>[];
    final client = await _cliente((request) {
      requisicoes.add(request);
      return _json(request, {'Key': 'vethome-fotos/imagem.jpg', 'Id': 'foto'});
    });
    addTearDown(client.dispose);
    final imagem = XFile.fromData(Uint8List.fromList([0xff, 0xd8, 0xff, 0x00]));
    final caminho = await armazenarFotoPerfil(imagem, _usuarioId, client: client);
    expect(caminho, startsWith('supabase://$_usuarioId/perfil/'));
    expect(requisicoes.single.url.path, contains('/vethome-fotos/$_usuarioId/perfil/'));
    expect(
      utf8.decode(requisicoes.single.bodyBytes, allowMalformed: true),
      contains(RegExp('content-type: image/jpeg', caseSensitive: false)),
    );
    await expectLater(
      armazenarFotoPerfil(imagem, 'outra-pessoa', client: client),
      throwsStateError,
    );
    await expectLater(
      armazenarFotoPet(XFile.fromData(Uint8List.fromList([1, 2, 3])), _petId, client: client),
      throwsArgumentError,
    );
    expect(requisicoes, hasLength(1));
  });
}
