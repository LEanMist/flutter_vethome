import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_vethome/pages/cadastro_page.dart';
import 'package:flutter_vethome/pages/menu_page.dart';
import 'package:flutter_vethome/repositories/usuario_repository.dart';
import 'package:flutter_vethome/services/cep_lookup_service.dart';
import 'package:flutter_vethome/widgets/campo_cadastro.dart';

void main() {
  testWidgets('campos longos mantêm uma linha com rolagem horizontal', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MaterialApp(home: InformacoesCadastroPage()));

    for (final titulo in ['Nome Completo', 'CPF', 'Telefone/Celular', 'Endereço']) {
      final campo = find.byWidgetPredicate(
        (widget) => widget is CampoCadastro && widget.titulo == titulo,
      );
      final texto = find.descendant(of: campo, matching: find.byType(TextField));
      await tester.ensureVisible(texto);
      await tester.enterText(
        texto,
        '12345678901234567890123456789012345678901234567890',
      );
      await tester.pumpAndSettle();

      final textField = tester.widget<TextField>(texto);
      expect(textField.maxLines, 1);
      expect(textField.expands, isFalse);
      expect(textField.controller!.text.length, 50);
      final scroll = find.descendant(of: texto, matching: find.byType(Scrollable));
      final posicao = tester.state<ScrollableState>(scroll).position;
      expect(posicao.axis, Axis.horizontal);
      expect(posicao.maxScrollExtent, greaterThan(0));
      await tester.drag(texto, const Offset(200, 0));
      await tester.pumpAndSettle();
      expect(posicao.pixels, lessThan(posicao.maxScrollExtent));
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('erros ficam abaixo dos campos e desaparecem ao corrigir', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MaterialApp(home: InformacoesCadastroPage()));
    await tester.ensureVisible(find.text('Cadastrar'));
    await tester.tap(find.text('Cadastrar'));
    await tester.pumpAndSettle();

    Finder campo(String titulo) => find.byWidgetPredicate(
      (widget) => widget is CampoCadastro && widget.titulo == titulo,
    );
    final cpf = campo('CPF');
    final campoCpf = find.descendant(of: cpf, matching: find.byType(TextField));
    final erroCpf = find.descendant(
      of: cpf,
      matching: find.text('Informe um CPF válido.'),
    );
    await tester.ensureVisible(cpf);
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(erroCpf).dy,
      greaterThanOrEqualTo(tester.getBottomLeft(campoCpf).dy),
    );
    expect(
      tester.getBottomLeft(erroCpf).dy,
      lessThanOrEqualTo(tester.getTopLeft(campo('Telefone/Celular')).dy),
    );
    expect(tester.widget<TextField>(campoCpf).decoration!.errorText, isNull);

    final senha = campo('Senha');
    final campoSenha = find.descendant(
      of: senha,
      matching: find.byType(TextField),
    );
    final erroSenha = find.descendant(
      of: senha,
      matching: find.text(
        'Use 8 caracteres ou mais, com letras maiúsculas, minúsculas e números.',
      ),
    );
    await tester.ensureVisible(senha);
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(erroSenha).dy,
      greaterThanOrEqualTo(tester.getBottomLeft(campoSenha).dy),
    );
    expect(
      tester.getBottomLeft(erroSenha).dy,
      lessThanOrEqualTo(tester.getTopLeft(campo('Confirmar Senha')).dy),
    );
    expect(tester.getSize(erroSenha).height, greaterThan(20));

    await tester.ensureVisible(campoCpf);
    await tester.enterText(campoCpf, '52998224725');
    await tester.pump();
    expect(erroCpf, findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('cadastro filtra espaços nas credenciais e aceita apenas dígitos no número', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: InformacoesCadastroPage()));
    for (final index in [11, 12, 13, 14]) {
      final campo = find.byType(TextField).at(index);
      await tester.ensureVisible(campo);
      await tester.enterText(campo, '  Ab c1\t');
      expect(tester.widget<TextField>(campo).controller!.text, 'Abc1');
    }
    final numero = find.byType(TextField).at(8);
    await tester.ensureVisible(numero);
    await tester.enterText(numero, '12a -3');
    final campoNumero = tester.widget<TextField>(numero);
    expect(campoNumero.keyboardType, TextInputType.number);
    expect(campoNumero.controller!.text, '123');
    expect(tester.takeException(), isNull);
  });

  testWidgets('password focus border fills the complete field height', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: InformacoesCadastroPage()));

    for (final index in [13, 14]) {
      final passwordField = find.byType(TextField).at(index);
      await tester.ensureVisible(passwordField);
      await tester.tap(passwordField);
      await tester.pump();

      final inputDecorator = find.descendant(
        of: passwordField,
        matching: find.byType(InputDecorator),
      );
      expect(tester.getSize(inputDecorator).height, 50);
      final decoration = tester
          .widget<InputDecorator>(inputDecorator)
          .decoration;
      expect(
        decoration.contentPadding!.resolve(TextDirection.ltr).vertical,
        greaterThan(0),
      );
    }
  });

  testWidgets('does not save an empty registration', (tester) async {
    final repository = InMemoryUsuarioRepository();

    await tester.pumpWidget(
      MaterialApp(home: InformacoesCadastroPage(usuarioRepository: repository)),
    );

    final botaoCadastrar = find.text('Cadastrar');
    await tester.ensureVisible(botaoCadastrar);
    await tester.tap(botaoCadastrar);
    await tester.pump();
    await tester.pumpAndSettle();

    expect(repository.findAll(), isEmpty);
    expect(find.text('Informe seu nome completo.'), findsWidgets);
    expect(find.text('Informe sua data de nascimento.'), findsOneWidget);
  });

  testWidgets('saves a valid registration', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repository = InMemoryUsuarioRepository();

    await tester.pumpWidget(
      MaterialApp(
        home: InformacoesCadastroPage(
          usuarioRepository: repository,
          cepLookupService: _FakeCepLookupService(),
        ),
      ),
    );

    Future<void> preencherCampo(int index, String valor) async {
      final campo = find.byType(TextField).at(index);
      await tester.ensureVisible(campo);
      await tester.enterText(campo, valor);
    }

    await preencherCampo(0, 'Ana Souza');

    final campoData = find.byType(TextField).at(1);
    await tester.ensureVisible(campoData);
    await tester.tap(campoData);
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    final campoGenero = find.byType(TextField).at(2);
    await tester.ensureVisible(campoGenero);
    await tester.tap(campoGenero);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Feminino'));
    await tester.pumpAndSettle();

    await preencherCampo(3, '52998224725');
    await preencherCampo(4, '11987654321');
    await preencherCampo(5, '11987654321');
    await preencherCampo(6, '01001000');
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(find.byType(TextField).at(7)).controller!.text,
      'Rua das Flores',
    );
    expect(
      tester.widget<TextField>(find.byType(TextField).at(9)).controller!.text,
      'São Paulo',
    );
    expect(
      tester.widget<TextField>(find.byType(TextField).at(8)).controller!.text,
      isEmpty,
    );
    await preencherCampo(8, '42');
    await preencherCampo(10, 'Apto 2');
    await preencherCampo(11, 'ana@example.com');
    await preencherCampo(12, 'ana@example.com');
    await preencherCampo(13, 'SenhaForte1');
    await preencherCampo(14, 'SenhaForte1');

    final botaoCadastrar = find.text('Cadastrar');
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -400),
    );
    await tester.pumpAndSettle();
    await tester.tap(botaoCadastrar);

    await tester.pump();
    expect(repository.findAll(), hasLength(1));
    expect(repository.findAll().single.nome, 'Ana Souza');
    expect(repository.findByEmail('ana@example.com'), isNotNull);
    expect(
      repository.autenticar('ana@example.com', 'SenhaForte1')?.email,
      'ana@example.com',
    );

    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.byType(MenuPage), findsOneWidget);
    await tester.tap(find.byTooltip('Perfil'));
    await tester.pumpAndSettle();

    expect(find.text('Ana Souza'), findsOneWidget);
  });

  testWidgets('online registration shows loading screen before destination', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repository = InMemoryUsuarioRepository();

    await tester.pumpWidget(
      MaterialApp(
        home: InformacoesCadastroPage(
          usuarioRepository: repository,
          cepLookupService: _FakeCepLookupService(),
          emailAutenticado: 'ana@example.test',
          destinoOnlineBuilder: (_) => const Scaffold(
            body: Center(child: Text('Menu conectado')),
          ),
        ),
      ),
    );

    Future<void> preencherCampo(int index, String valor) async {
      final campo = find.byType(TextField).at(index);
      await tester.ensureVisible(campo);
      await tester.enterText(campo, valor);
    }

    await preencherCampo(0, 'Ana Souza');
    final campoData = find.byType(TextField).at(1);
    await tester.ensureVisible(campoData);
    await tester.tap(campoData);
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    final campoGenero = find.byType(TextField).at(2);
    await tester.ensureVisible(campoGenero);
    await tester.tap(campoGenero);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Feminino'));
    await tester.pumpAndSettle();

    await preencherCampo(3, '52998224725');
    await preencherCampo(4, '11987654321');
    await preencherCampo(5, '11987654321');
    await preencherCampo(6, '01001000');
    await tester.pumpAndSettle();
    await preencherCampo(8, '42');
    await preencherCampo(10, 'Apto 2');
    expect(find.text('E-mail'), findsNothing);
    expect(find.text('Senha'), findsNothing);

    final botaoCadastrar = find.text('Cadastrar');
    await tester.ensureVisible(botaoCadastrar);
    await tester.tap(botaoCadastrar);
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(repository.findByEmail('ana@example.test'), isNotNull);
    expect(find.text('Cadastro realizado!'), findsOneWidget);
    expect(find.text('Menu conectado'), findsNothing);

    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.text('Menu conectado'), findsOneWidget);
  });

  for (final caso in ['rua', 'cidade', 'inexistente', 'sem rua', 'falha']) {
    testWidgets('não cadastra quando a confirmação do CEP falha: $caso', (
      tester,
    ) async {
      final repository = InMemoryUsuarioRepository();
      var chamadas = 0;
      final service = _FakeCepLookupService((_) async {
        chamadas++;
        if (chamadas == 1) {
          return const EnderecoCep(
            logradouro: 'Rua das Flores',
            cidade: 'São Paulo',
          );
        }
        if (caso == 'falha') throw Exception('rede');
        if (caso == 'inexistente') return null;
        if (caso == 'sem rua') {
          return const EnderecoCep(logradouro: '', cidade: 'São Paulo');
        }
        return const EnderecoCep(
          logradouro: 'Rua das Flores',
          cidade: 'São Paulo',
        );
      });
      await _preencherCadastro(tester, repository, service);
      if (caso == 'rua' || caso == 'cidade') {
        final campo = find.byType(TextField).at(caso == 'rua' ? 7 : 9);
        await tester.ensureVisible(campo);
        await tester.enterText(campo, 'Divergente');
      }
      final botao = find.text('Cadastrar');
      await tester.ensureVisible(botao);
      await tester.tap(botao);
      await tester.pumpAndSettle();
      expect(repository.findAll(), isEmpty);
      expect(find.byType(InformacoesCadastroPage), findsOneWidget);
      final mensagem = caso == 'falha'
          ? 'Não foi possível consultar o CEP. Tente novamente.'
          : caso == 'inexistente' || caso == 'sem rua'
          ? 'Não foi possível confirmar a rua e a cidade para este CEP.'
          : 'A rua ou a cidade não corresponde ao CEP informado.';
      expect(find.text(mensagem), findsWidgets);
    });
  }

  testWidgets(
    'não cadastra dados alterados durante a consulta nem consulta duas vezes',
    (tester) async {
      final repository = InMemoryUsuarioRepository();
      final pendente = Completer<EnderecoCep?>();
      var chamadas = 0;
      final service = _FakeCepLookupService((_) {
        chamadas++;
        if (chamadas == 1) {
          return Future.value(
            const EnderecoCep(
              logradouro: 'Rua das Flores',
              cidade: 'São Paulo',
            ),
          );
        }
        return pendente.future;
      });
      await _preencherCadastro(tester, repository, service);
      final botao = find.text('Cadastrar');
      await tester.ensureVisible(botao);
      await tester.tap(botao);
      await tester.pump();
      await tester.tap(botao);
      expect(chamadas, 2);
      final campoEmail = find.byType(TextField).at(11);
      await tester.ensureVisible(campoEmail);
      await tester.enterText(campoEmail, 'novo@example.com');
      pendente.complete(
        const EnderecoCep(logradouro: 'Rua das Flores', cidade: 'São Paulo'),
      );
      await tester.pumpAndSettle();
      expect(repository.findAll(), isEmpty);
      expect(
        find.text('Os dados mudaram. Cadastre novamente.'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'consulta automática não substitui endereço editado enquanto espera',
    (tester) async {
      final pendente = Completer<EnderecoCep?>();
      await tester.pumpWidget(
        MaterialApp(
          home: InformacoesCadastroPage(
            usuarioRepository: InMemoryUsuarioRepository(),
            cepLookupService: _FakeCepLookupService((_) => pendente.future),
          ),
        ),
      );
      final cep = find.byType(TextField).at(6);
      final endereco = find.byType(TextField).at(7);
      final cidade = find.byType(TextField).at(9);
      await tester.ensureVisible(cep);
      await tester.enterText(cep, '01001000');
      await tester.ensureVisible(endereco);
      await tester.enterText(endereco, 'Rua digitada');
      await tester.ensureVisible(cidade);
      await tester.enterText(cidade, 'Cidade digitada');
      pendente.complete(
        const EnderecoCep(
          logradouro: 'Rua consultada',
          cidade: 'Cidade consultada',
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(endereco).controller!.text,
        'Rua digitada',
      );
      expect(
        tester.widget<TextField>(cidade).controller!.text,
        'Cidade digitada',
      );
    },
  );
}

class _FakeCepLookupService implements CepLookupService {
  _FakeCepLookupService([this.resposta]);

  final Future<EnderecoCep?> Function(String)? resposta;

  @override
  Future<EnderecoCep?> consultar(String cep) async {
    if (resposta != null) return resposta!(cep);
    return const EnderecoCep(logradouro: 'Rua das Flores', cidade: 'São Paulo');
  }
}

Future<void> _preencherCadastro(
  WidgetTester tester,
  InMemoryUsuarioRepository repository,
  CepLookupService service,
) async {
  await tester.binding.setSurfaceSize(const Size(390, 900));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MaterialApp(
      home: InformacoesCadastroPage(
        usuarioRepository: repository,
        cepLookupService: service,
      ),
    ),
  );
  Future<void> preencher(int index, String valor) async {
    final campo = find.byType(TextField).at(index);
    await tester.ensureVisible(campo);
    await tester.enterText(campo, valor);
  }

  await preencher(0, 'Ana Souza');
  await tester.ensureVisible(find.byType(TextField).at(1));
  await tester.tap(find.byType(TextField).at(1));
  await tester.pumpAndSettle();
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.byType(TextField).at(2));
  await tester.tap(find.byType(TextField).at(2));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Feminino'));
  await tester.pumpAndSettle();
  await preencher(3, '52998224725');
  await preencher(4, '11987654321');
  await preencher(5, '11987654321');
  await preencher(6, '01001000');
  await tester.pumpAndSettle();
  await preencher(8, '42');
  await preencher(11, 'ana@example.com');
  await preencher(12, 'ana@example.com');
  await preencher(13, 'SenhaForte1');
  await preencher(14, 'SenhaForte1');
}
