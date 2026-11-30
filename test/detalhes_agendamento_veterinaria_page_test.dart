import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_vethome/models/agendamento.dart';
import 'package:flutter_vethome/models/pet.dart';
import 'package:flutter_vethome/pages_veterinaria/detalhes_agendamento_veterinaria_page.dart';
import 'package:flutter_vethome/widgets/campo_cadastro.dart';

void main() {
  testWidgets('apresenta dados do pet e descrição em card separado', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final pet = Pet(
      id: 'pet',
      usuarioId: 'usuario',
      tipo: PetType.cachorro,
      nome: 'Luna',
      genero: PetGenero.femea,
      peso: 4.5,
      dataNascimento: DateTime(2020, 5, 6),
      raca: 'Poodle',
    );
    const descricao = 'Observações importantes para o atendimento.';
    const endereco =
        'Rua de Teste, 123, Apartamento 45, São Paulo, CEP 01001000';
    await tester.pumpWidget(
      MaterialApp(
        home: DetalhesAgendamentoVeterinariaPage(
          agendamento: _agendamento(descricao: descricao, endereco: endereco),
          usuario: null,
          pet: pet,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Usuário não encontrado'), findsOneWidget);
    expect(find.text('Consulta'), findsOneWidget);
    expect(find.text('Descrição:'), findsNothing);
    expect(find.byType(CampoCadastro), findsNWidgets(4));
    expect(find.text('Fêmea'), findsOneWidget);
    expect(find.text('4,5 kg'), findsOneWidget);
    expect(find.text('06/05/2020'), findsOneWidget);
    expect(find.text('Poodle'), findsOneWidget);
    for (final valor in ['Fêmea', '4,5 kg', '06/05/2020', 'Poodle']) {
      final texto = tester.widget<Text>(find.text(valor));
      final painter = TextPainter(
        text: TextSpan(text: texto.data, style: texto.style),
        textDirection: TextDirection.ltr,
      )..layout();
      expect(
        tester.getSize(find.text(valor)).width,
        greaterThanOrEqualTo(painter.width),
        reason: '$valor não deve ficar cortado',
      );
      painter.dispose();
    }

    final scrollable = find.descendant(
      of: find.byType(DetalhesAgendamentoVeterinariaPage),
      matching: find.byType(Scrollable),
    );
    await tester.scrollUntilVisible(
      find.text(endereco),
      200,
      scrollable: scrollable,
    );
    expect(find.text('01/01/2100 - 12:00'), findsOneWidget);
    expect(find.text('PetLove'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text(descricao),
      200,
      scrollable: scrollable,
    );
    final card = find.ancestor(
      of: find.text('Descrição:'),
      matching: find.byType(Column),
    ).first;
    expect(
      find.descendant(of: card, matching: find.text(descricao)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: card, matching: find.text('Descrição:')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: card, matching: find.text('Consulta')),
      findsNothing,
    );
    expect(find.text('Editar'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('mostra mensagem quando pet e descrição não estão disponíveis', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: DetalhesAgendamentoVeterinariaPage(
          agendamento: _agendamento(),
          usuario: null,
          pet: null,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Pet não encontrado'), findsOneWidget);
    expect(find.byType(CampoCadastro), findsNothing);
    expect(find.text('Não informado'), findsOneWidget);
    expect(find.text('Não informada'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

Agendamento _agendamento({String descricao = '', String endereco = ''}) =>
    Agendamento(
      usuarioId: 'usuario',
      petId: 'pet',
      data: DateTime(2100),
      horario: '12:00',
      servicos: const [
        ServicoAgendamento(
          id: 'consulta',
          categoria: CategoriaServico.exames,
          nome: 'Consulta',
        ),
      ],
      convenio: ConvenioAgendamento.petlove,
      descricao: descricao,
      endereco: endereco,
    );
