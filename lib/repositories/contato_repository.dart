import 'package:supabase_flutter/supabase_flutter.dart';

class MensagemContato {
  const MensagemContato({
    required this.id,
    required this.usuarioId,
    required this.autorId,
    required this.texto,
    required this.criadaEm,
    required this.lidaEm,
  });

  final int id;
  final String usuarioId;
  final String autorId;
  final String texto;
  final DateTime criadaEm;
  final DateTime? lidaEm;

  factory MensagemContato.fromMap(Map<String, dynamic> map) => MensagemContato(
    id: map['id'] as int,
    usuarioId: map['usuario_id'] as String,
    autorId: map['autor_id'] as String,
    texto: map['texto'] as String,
    criadaEm: DateTime.parse(map['criada_em'] as String),
    lidaEm: map['lida_em'] == null
        ? null
        : DateTime.parse(map['lida_em'] as String),
  );
}

class ConversaContato {
  const ConversaContato({
    required this.usuarioId,
    required this.nome,
    required this.ultimaMensagem,
    required this.ultimaMensagemEm,
    required this.naoLidas,
  });

  final String usuarioId;
  final String nome;
  final String ultimaMensagem;
  final DateTime ultimaMensagemEm;
  final int naoLidas;

  factory ConversaContato.fromMap(Map<String, dynamic> map) => ConversaContato(
    usuarioId: map['usuario_id'] as String,
    nome: map['nome'] as String,
    ultimaMensagem: map['ultima_mensagem'] as String,
    ultimaMensagemEm: DateTime.parse(map['ultima_mensagem_em'] as String),
    naoLidas: map['nao_lidas'] as int,
  );
}

abstract interface class ContatoStore {
  String get usuarioAutenticadoId;

  /// Retorna as mensagens da mais antiga à mais recente, por ID.
  Future<List<MensagemContato>> mensagens(String usuarioId);
  Future<List<ConversaContato>> conversasVeterinaria();
  Future<void> enviar(String usuarioId, String texto);
  Future<int> marcarLidas(String usuarioId, List<int> mensagemIds);
}

class ContatoRepository implements ContatoStore {
  const ContatoRepository(this.client);

  final SupabaseClient client;

  @override
  String get usuarioAutenticadoId {
    final id = client.auth.currentUser?.id;
    if (id == null) {
      throw StateError('É necessário entrar na conta para acessar o contato.');
    }
    return id;
  }

  @override
  Future<List<MensagemContato>> mensagens(String usuarioId) async {
    usuarioAutenticadoId;
    final mensagens = <MensagemContato>[];
    const tamanhoPagina = 500;
    for (var inicio = 0; ; inicio += tamanhoPagina) {
      final rows = await client
          .from('mensagens')
          .select('id, usuario_id, autor_id, texto, criada_em, lida_em')
          .eq('usuario_id', usuarioId)
          .order('id', ascending: true)
          .range(inicio, inicio + tamanhoPagina - 1);
      mensagens.addAll(rows.map(MensagemContato.fromMap));
      if (rows.length < tamanhoPagina) break;
    }
    return mensagens;
  }

  @override
  Future<List<ConversaContato>> conversasVeterinaria() async {
    usuarioAutenticadoId;
    final rows = await client.rpc('listar_conversas_veterinaria');
    return (rows as List<dynamic>)
        .map((row) => ConversaContato.fromMap(row as Map<String, dynamic>))
        .toList(growable: false);
  }

  @override
  Future<void> enviar(String usuarioId, String texto) async {
    final conteudo = texto.trim();
    if (conteudo.isEmpty || conteudo.length > 4000) {
      throw ArgumentError('A mensagem deve ter entre 1 e 4000 caracteres.');
    }
    await client.from('mensagens').insert({
      'usuario_id': usuarioId,
      'autor_id': usuarioAutenticadoId,
      'texto': conteudo,
    });
  }

  @override
  Future<int> marcarLidas(String usuarioId, List<int> mensagemIds) async {
    usuarioAutenticadoId;
    var total = 0;
    const tamanhoLote = 500;
    for (var inicio = 0; inicio < mensagemIds.length; inicio += tamanhoLote) {
      final fim = (inicio + tamanhoLote).clamp(0, mensagemIds.length);
      total +=
          await client.rpc(
                'marcar_mensagens_visualizadas',
                params: {
                  'p_usuario_id': usuarioId,
                  'p_mensagem_ids': mensagemIds.sublist(inicio, fim),
                },
              )
              as int;
    }
    return total;
  }
}
