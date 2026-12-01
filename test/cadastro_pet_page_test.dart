import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_vethome/pages/cadastro_pet_page.dart';
import 'package:flutter_vethome/repositories/pet_repository.dart';
import 'package:flutter_vethome/themes/vet_cores.dart';
import 'package:flutter_vethome/widgets/campo_cadastro.dart';

void main() {
  testWidgets('campos do cadastro do pet usam uma linha com rolagem', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: CadastroPetPage(
          usuarioId: 'usuario-1',
          destinoBuilder: (_) => const SizedBox.shrink(),
        ),
      ),
    );
    for (final campo in tester.widgetList<TextField>(find.byType(TextField))) {
      expect(campo.maxLines, 1);
      expect(campo.expands, isFalse);
    }
    final nome = find.descendant(
      of: find.byWidgetPredicate(
        (widget) => widget is CampoCadastro && widget.titulo == 'Nome do animal',
      ),
      matching: find.byType(TextField),
    );
    const valor = 'Um nome muito comprido para o animal de estimação';
    await tester.enterText(nome, valor);
    await tester.pumpAndSettle();
    final scroll = tester.state<ScrollableState>(
      find.descendant(of: nome, matching: find.byType(Scrollable)),
    );
    expect(tester.widget<TextField>(nome).controller!.text, valor);
    expect(scroll.position.axis, Axis.horizontal);
    expect(scroll.position.maxScrollExtent, greaterThan(0));
    await tester.drag(nome, const Offset(200, 0));
    await tester.pumpAndSettle();
    expect(scroll.position.pixels, lessThan(scroll.position.maxScrollExtent));
    expect(tester.takeException(), isNull);
  });

  testWidgets('cadastro valida peso e salva vírgula e zeros corretamente', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final pets = InMemoryPetRepository();
    await tester.pumpWidget(
      MaterialApp(
        home: CadastroPetPage(
          usuarioId: 'usuario-1',
          petRepository: pets,
          destinoBuilder: (_) => const SizedBox.shrink(),
        ),
      ),
    );
    Finder campo(String titulo) => find.descendant(
      of: find.byWidgetPredicate(
        (widget) => widget is CampoCadastro && widget.titulo == titulo,
      ),
      matching: find.byType(TextField),
    );
    Future<void> tocar(Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    await tocar(campo('Tipo de animal'));
    await tester.tap(find.text('Cachorro'));
    await tester.pumpAndSettle();
    await tester.enterText(campo('Nome do animal'), '   ');
    await tocar(campo('Gênero/Sexo'));
    await tester.tap(find.text('Macho'));
    await tester.pumpAndSettle();
    await tester.enterText(campo('Peso Kg'), '49,1');
    await tester.enterText(campo('Peso Kg'), '49,12');
    expect(tester.widget<TextField>(campo('Peso Kg')).controller!.text, '49,1');
    await tester.enterText(campo('Peso Kg'), '-1');
    expect(tester.widget<TextField>(campo('Peso Kg')).controller!.text, '49,1');
    await tester.enterText(campo('Peso Kg'), '000,0');
    await tocar(campo('Data de nascimento'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.enterText(campo('Raça'), 'Shih Tzu');
    await tocar(find.text('Cadastrar'));
    expect(find.text('Peso deve ser maior que zero.'), findsWidgets);
    expect(pets.findAll(), isEmpty);

    await tester.enterText(campo('Peso Kg'), '049,0');
    await tocar(find.text('Cadastrar'));
    expect(find.text('Nome do animal é obrigatório.'), findsWidgets);
    expect(pets.findAll(), isEmpty);
    await tester.enterText(campo('Nome do animal'), 'Meu Pet');
    await tocar(find.text('Cadastrar'));
    expect(pets.findAll().single.peso, 49);
    expect(pets.findAll().single.nome, 'Meu Pet');
    expect(pets.findAll().single.raca, 'Shih Tzu');
  });

  testWidgets('cadastro exige gênero e data de nascimento', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: CadastroPetPage(
          usuarioId: 'usuario-1',
          destinoBuilder: (_) => const SizedBox.shrink(),
        ),
      ),
    );
    Finder campo(String titulo) => find.descendant(
      of: find.byWidgetPredicate(
        (widget) => widget is CampoCadastro && widget.titulo == titulo,
      ),
      matching: find.byType(TextField),
    );
    await tester.enterText(campo('Peso Kg'), '2');
    await tester.ensureVisible(find.text('Cadastrar'));
    await tester.tap(find.text('Cadastrar'));
    await tester.pumpAndSettle();
    expect(find.text('Selecione o gênero do pet.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.ensureVisible(campo('Gênero/Sexo'));
    await tester.tap(campo('Gênero/Sexo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Macho'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Cadastrar'));
    await tester.tap(find.text('Cadastrar'));
    await tester.pumpAndSettle();
    expect(find.text('Selecione a data de nascimento do pet.'), findsOneWidget);
  });

  testWidgets('pet type and gender use bottom sheet selectors', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: CadastroPetPage(
          usuarioId: 'usuario-1',
          destinoBuilder: (_) => const SizedBox.shrink(),
        ),
      ),
    );

    final primeiroCampo = find.byType(CampoCadastro).first;
    final icone = find.descendant(
      of: primeiroCampo,
      matching: find.byIcon(Icons.pets),
    );
    expect(tester.widget<Icon>(icone).color, VetCores.rosaEscuro);
    final campos = find.byType(TextField);
    expect(
      tester.widget<TextField>(campos.first).style!.color,
      VetCores.marrom,
    );
    expect(tester.widget<TextField>(campos.first).textAlign, TextAlign.start);
    await tester.ensureVisible(campos.at(0));
    await tester.tap(campos.at(0));
    await tester.pumpAndSettle();

    expect(find.text('Selecione o tipo de animal'), findsOneWidget);
    await tester.tap(find.text('Gato'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(campos.at(0)).controller!.text, 'Gato');

    await tester.ensureVisible(campos.at(2));
    await tester.tap(campos.at(2));
    await tester.pumpAndSettle();

    expect(find.text('Selecione o gênero do pet'), findsOneWidget);
    await tester.tap(find.text('Fêmea'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(campos.at(2)).controller!.text, 'Fêmea');
  });

  testWidgets('campo de gênero usa o asset marrom', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: CadastroPetPage(
          usuarioId: 'usuario-1',
          destinoBuilder: (_) => const SizedBox.shrink(),
        ),
      ),
    );

    final imagemGenero = find.byWidgetPredicate(
      (widget) =>
          widget is Image &&
          widget.image is AssetImage &&
          (widget.image as AssetImage).assetName ==
              'assets/imagens/genero_iconeMarrom50.png',
    );
    expect(imagemGenero, findsOneWidget);
    expect(
      tester.widget<Image>(imagemGenero).filterQuality,
      FilterQuality.none,
    );
    expect(tester.widget<Image>(imagemGenero).width, 28);
  });

  testWidgets('cor configurável também se aplica ao campo editável', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: CampoCadastro(
            titulo: 'Nome',
            icone: Icons.pets,
            altura: 40,
            largura: 200,
            tamanhoIcone: 32,
            tamanhoIconeInterno: 19,
            fonteLabel: 11,
            corTexto: Colors.white,
          ),
        ),
      ),
    );
    expect(
      tester.widget<TextField>(find.byType(TextField)).style!.color,
      Colors.white,
    );
  });
}
