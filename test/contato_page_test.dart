import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_vethome/pages/contato_page.dart';
import 'package:flutter_vethome/pages_veterinaria/contato_veterinaria_page.dart';
import 'package:flutter_vethome/repositories/contato_repository.dart';

class _ContatoFake implements ContatoStore {
  _ContatoFake(this.id);

  final String id;
  final List<MensagemContato> dados = [];
  final List<List<int>> leituras = [];
  bool falharEnvio = false;

  @override
  String get usuarioAutenticadoId => id;

  @override
  Future<List<MensagemContato>> mensagens(String usuarioId) async =>
      dados.where((m) => m.usuarioId == usuarioId).toList();

  @override
  Future<void> enviar(String usuarioId, String texto) async {
    if (falharEnvio) throw StateError('Falha simulada');
    dados.add(
      MensagemContato(
        id: dados.length + 1,
        usuarioId: usuarioId,
        autorId: id,
        texto: texto.trim(),
        criadaEm: DateTime.utc(2026),
        lidaEm: null,
      ),
    );
  }

  @override
  Future<int> marcarLidas(String usuarioId, List<int> mensagemIds) async {
    leituras.add(List.of(mensagemIds));
    for (var i = 0; i < dados.length; i++) {
      final m = dados[i];
      if (mensagemIds.contains(m.id)) {
        dados[i] = MensagemContato(
          id: m.id,
          usuarioId: m.usuarioId,
          autorId: m.autorId,
          texto: m.texto,
          criadaEm: m.criadaEm,
          lidaEm: DateTime.utc(2026),
        );
      }
    }
    return mensagemIds.length;
  }

  @override
  Future<List<ConversaContato>> conversasVeterinaria() async => [
    ConversaContato(
      usuarioId: 'usuario',
      nome: 'Ana',
      ultimaMensagem: 'Preciso de ajuda',
      ultimaMensagemEm: DateTime.utc(2026),
      naoLidas: 1,
    ),
  ];
}

void main() {
  testWidgets('não apresenta mensagens locais quando não há conexão', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: ContatoPage())),
    );
    expect(find.textContaining('Contato indisponível'), findsOneWidget);
    expect(find.byTooltip('Enviar mensagem'), findsNothing);
  });

  testWidgets('envia somente após confirmação e preserva texto em erro', (
    tester,
  ) async {
    final repository = _ContatoFake('usuario');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChatContato(
            contatoRepository: repository,
            usuarioId: 'usuario',
            nomeUsuario: 'Ana',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    repository.falharEnvio = true;
    await tester.enterText(find.byType(TextField), 'Mensagem importante');
    await tester.tap(find.byTooltip('Enviar mensagem'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Não foi possível enviar'), findsOneWidget);
    expect(repository.dados, isEmpty);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'Mensagem importante',
    );
    repository.falharEnvio = false;
    await tester.tap(find.byTooltip('Enviar mensagem'));
    await tester.pumpAndSettle();
    expect(repository.dados.single.texto, 'Mensagem importante');
    expect(find.text('Mensagem importante'), findsOneWidget);
  });

  testWidgets('atualiza respostas e marca somente mensagens visíveis', (
    tester,
  ) async {
    final repository = _ContatoFake('usuario');
    for (var i = 1; i <= 30; i++) {
      repository.dados.add(
        MensagemContato(
          id: i,
          usuarioId: 'usuario',
          autorId: 'vet',
          texto: 'Resposta $i',
          criadaEm: DateTime.utc(2026),
          lidaEm: null,
        ),
      );
    }
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChatContato(
            contatoRepository: repository,
            usuarioId: 'usuario',
            nomeUsuario: 'Ana',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final lidas = repository.leituras.expand((ids) => ids).toSet();
    expect(lidas, isNotEmpty);
    expect(lidas, contains(30));
    expect(lidas, isNot(contains(1)));
    repository.dados.add(
      MensagemContato(
        id: 31,
        usuarioId: 'usuario',
        autorId: 'vet',
        texto: 'Nova resposta',
        criadaEm: DateTime.utc(2026),
        lidaEm: null,
      ),
    );
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('Nova resposta'), findsOneWidget);
  });

  testWidgets('veterinária vê a lista e responde no chat individual', (
    tester,
  ) async {
    final repository = _ContatoFake('vet');
    repository.dados.add(
      MensagemContato(
        id: 1,
        usuarioId: 'usuario',
        autorId: 'usuario',
        texto: 'Preciso de ajuda',
        criadaEm: DateTime.utc(2026),
        lidaEm: null,
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ContatoVeterinariaPage(contatoRepository: repository),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Ana'), findsOneWidget);
    expect(find.text('Preciso de ajuda'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    await tester.tap(find.text('Ana'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Voltar'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Olá, Ana');
    await tester.tap(find.byTooltip('Enviar mensagem'));
    await tester.pumpAndSettle();
    expect(repository.dados.last.autorId, 'vet');
    expect(repository.dados.last.texto, 'Olá, Ana');
  });
}
