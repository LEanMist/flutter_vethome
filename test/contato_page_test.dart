import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_inset_shadow/flutter_inset_shadow.dart' as inset;
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_vethome/pages/contato_page.dart';
import 'package:flutter_vethome/pages_veterinaria/contato_veterinaria_page.dart';
import 'package:flutter_vethome/repositories/contato_repository.dart';
import 'package:flutter_vethome/themes/vet_cores.dart';

class _ContatoFake implements ContatoStore {
  _ContatoFake(this.id);

  final String id;
  final List<MensagemContato> dados = [];
  final List<List<int>> leituras = [];
  bool falharEnvio = false;
  List<ConversaContato>? conversas;
  Completer<void>? esperaMensagens;

  @override
  String get usuarioAutenticadoId => id;

  @override
  Future<List<MensagemContato>> mensagens(String usuarioId) async {
    final resultado = dados.where((m) => m.usuarioId == usuarioId).toList();
    await esperaMensagens?.future;
    return resultado;
  }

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
  Future<List<ConversaContato>> conversasVeterinaria() async =>
      conversas ??
      [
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
  for (final veterinaria in [false, true]) {
    testWidgets('conversa longa abre e envia no fim: vet=$veterinaria', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final repository = _ContatoFake(veterinaria ? 'vet' : 'usuario');
      for (var i = 1; i <= 30; i++) {
        repository.dados.add(
          MensagemContato(
            id: i,
            usuarioId: 'usuario',
            autorId: i.isEven ? 'vet' : 'usuario',
            texto: 'Mensagem $i',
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
              veterinaria: veterinaria,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Mensagem 30'), findsOneWidget);
      expect(find.text('Mensagem 1'), findsNothing);
      expect(
        tester.getTopLeft(find.text('Mensagem 29')).dy,
        lessThan(tester.getTopLeft(find.text('Mensagem 30')).dy),
      );
      await tester.enterText(find.byType(TextField), 'Mensagem enviada');
      await tester.tap(find.byTooltip('Enviar mensagem'));
      await tester.pumpAndSettle();
      expect(find.text('Mensagem enviada'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Mensagem 30')).dy,
        lessThan(tester.getTopLeft(find.text('Mensagem enviada')).dy),
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('envio atualiza o fim após consulta anterior pendente', (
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
    final espera = Completer<void>();
    repository.esperaMensagens = espera;
    await tester.pump(const Duration(seconds: 5));
    await tester.enterText(find.byType(TextField), 'Mensagem durante consulta');
    await tester.tap(find.byTooltip('Enviar mensagem'));
    await tester.pump();
    expect(repository.dados.single.texto, 'Mensagem durante consulta');
    repository.esperaMensagens = null;
    espera.complete();
    await tester.pumpAndSettle();
    expect(find.text('Mensagem durante consulta'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final veterinaria in [false, true]) {
    testWidgets(
      'mensagens ficam embaixo em ordem cronológica: vet=$veterinaria',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final repository = _ContatoFake(veterinaria ? 'vet' : 'usuario');
        for (var i = 1; i <= 2; i++) {
          repository.dados.add(
            MensagemContato(
              id: i,
              usuarioId: 'usuario',
              autorId: 'usuario',
              texto: i == 1 ? 'd' : 'a',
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
                veterinaria: veterinaria,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final lista = find.byType(ListView);
        expect(tester.widget<ListView>(lista).reverse, isTrue);
        expect(
          tester.getTopLeft(find.text('d')).dy,
          lessThan(tester.getTopLeft(find.text('a')).dy),
        );
        expect(
          tester.getBottomLeft(find.text('a')).dy,
          greaterThan(tester.getCenter(lista).dy),
        );
        await tester.enterText(find.byType(TextField), 'Mensagem nova');
        await tester.tap(find.byTooltip('Enviar mensagem'));
        await tester.pumpAndSettle();
        expect(
          tester.getTopLeft(find.text('a')).dy,
          lessThan(tester.getTopLeft(find.text('Mensagem nova')).dy),
        );
        expect(repository.dados.last.texto, 'Mensagem nova');
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('novas mensagens não deslocam quem lê mensagens antigas', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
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
    final lista = find.byType(ListView);
    await tester.drag(lista, const Offset(0, 350));
    await tester.pumpAndSettle();
    final limites = tester.getRect(lista);
    final mensagemVisivel =
        List.generate(30, (i) => find.text('Resposta ${i + 1}')).firstWhere(
          (finder) =>
              finder.evaluate().isNotEmpty &&
              limites.overlaps(tester.getRect(finder)),
        );
    final posicao = tester.getTopLeft(mensagemVisivel).dy;
    repository.dados.add(
      MensagemContato(
        id: 31,
        usuarioId: 'usuario',
        autorId: 'vet',
        texto: 'Resposta nova',
        criadaEm: DateTime.utc(2026),
        lidaEm: null,
      ),
    );
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(mensagemVisivel).dy, closeTo(posicao, 1));
    expect(repository.leituras.expand((ids) => ids), isNot(contains(31)));
    await tester.enterText(find.byType(TextField), 'Minha resposta');
    await tester.tap(find.byTooltip('Enviar mensagem'));
    await tester.pumpAndSettle();
    expect(find.text('Minha resposta'), findsOneWidget);
    expect(repository.dados.last.texto, 'Minha resposta');
    expect(tester.takeException(), isNull);
  });

  testWidgets('lista veterinária exibe cards, mensagens e rolagem', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repository = _ContatoFake('vet')
      ..conversas = List.generate(
        12,
        (i) => ConversaContato(
          usuarioId: 'usuario-$i',
          nome: 'Pessoa $i',
          ultimaMensagem: 'Última mensagem $i',
          ultimaMensagemEm: DateTime.utc(2026),
          naoLidas: i == 0 ? 105 : 0,
        ),
      );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          backgroundColor: VetCores.rosaFundo,
          body: ContatoVeterinariaPage(contatoRepository: repository),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Pessoa 0'), findsOneWidget);
    expect(find.text('Última mensagem 0'), findsOneWidget);
    expect(find.text('99+'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Container &&
            widget.decoration is BoxDecoration &&
            (widget.decoration as BoxDecoration).color == VetCores.rosaEscuro25,
      ),
      findsOneWidget,
    );
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Container &&
            widget.decoration is inset.BoxDecoration &&
            (widget.decoration as inset.BoxDecoration).color ==
                VetCores.rosaEscuro50,
      ),
      findsWidgets,
    );
    final icone = find.byIcon(Icons.person).first;
    final avatar = find.ancestor(
      of: icone,
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is Container &&
            widget.decoration is inset.BoxDecoration &&
            (widget.decoration as inset.BoxDecoration).color ==
                VetCores.rosaFundo,
      ),
    );
    expect(avatar, findsOneWidget);
    final decoration =
        tester.widget<Container>(avatar).decoration! as inset.BoxDecoration;
    expect((decoration.boxShadow!.single as inset.BoxShadow).inset, isTrue);

    await tester.tapAt(tester.getCenter(find.text('99+')));
    await tester.pumpAndSettle();
    expect(
      tester.widget<ChatContato>(find.byType(ChatContato)).usuarioId,
      'usuario-0',
    );
    await tester.tap(find.byTooltip('Voltar'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, -900));
    await tester.pumpAndSettle();
    expect(find.text('Pessoa 11'), findsOneWidget);
    expect(find.text('Última mensagem 11'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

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
