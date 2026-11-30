import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_vethome/models/agendamento.dart';
import 'package:flutter_vethome/models/pet.dart';
import 'package:flutter_vethome/pages_veterinaria/agendamentos_veterinaria_page.dart';
import 'package:flutter_vethome/pages_veterinaria/detalhes_agendamento_veterinaria_page.dart';
import 'package:flutter_vethome/repositories/agendamento_repository.dart';
import 'package:flutter_vethome/repositories/pet_repository.dart';
import 'package:flutter_vethome/repositories/usuario_repository.dart';
import 'package:flutter_vethome/widgets/item_agendamento.dart';

class _RepositorioComErro extends InMemoryAgendamentoRepository {
  @override
  Future<List<Agendamento>> findAll() => Future.error(StateError('falha'));
}

void main() {
  testWidgets('lista ativos do dia de todos os usuários em ordem e abre detalhes', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final usuarios = InMemoryUsuarioRepository(incluirUsuarioTeste: true);
    final usuario = usuarios.findAll().single;
    final pets = InMemoryPetRepository()..save(Pet(
      id: 'pet',
      usuarioId: usuario.id!,
      tipo: PetType.cachorro,
      nome: 'Max',
      genero: PetGenero.macho,
      peso: 4.5,
      dataNascimento: DateTime(2020, 5, 6),
      raca: 'Poodle',
    ));
    final repository = InMemoryAgendamentoRepository();
    final hoje = DateTime.now();
    final dia = DateTime(hoje.year, hoje.month + 1, 10);
    Agendamento novo(String nome, String horario, String usuarioId, {
      DateTime? data,
      StatusAgendamento status = StatusAgendamento.ativo,
    }) => Agendamento(
      usuarioId: usuarioId,
      petId: 'pet',
      data: data ?? dia,
      horario: horario,
      status: status,
      servicos: [
        ServicoAgendamento(id: nome, nome: nome, categoria: CategoriaServico.exames),
        const ServicoAgendamento(id: 'vacina', nome: 'Antirrábica', categoria: CategoriaServico.vacinas),
      ],
      convenio: ConvenioAgendamento.petlove,
      descricao: 'Informações de atendimento',
      endereco: 'Rua Exemplo, 123',
    );
    await repository.save(novo('Mais tarde', '15:00', 'outro-usuario'));
    await repository.save(novo('Hemograma', '12:00', usuario.id!));
    await repository.save(novo('Cancelado', '13:00', usuario.id!, status: StatusAgendamento.cancelado));
    await repository.save(novo('Concluído', '14:00', usuario.id!, status: StatusAgendamento.concluido));
    await repository.save(novo('Outro dia', '12:00', usuario.id!, data: dia.add(const Duration(days: 1))));

    await tester.pumpWidget(MaterialApp(home: Scaffold(
      body: AgendamentosVeterinariaPage(
        agendamentoRepository: repository,
        petRepository: pets,
        usuarioRepository: usuarios,
      ),
    )));
    await tester.pumpAndSettle();
    expect(find.text('Nenhum agendamento ativo neste dia.'), findsOneWidget);
    expect(find.text('Agendar consulta'), findsNothing);
    await tester.tap(find.byTooltip('Próximo mês'));
    await tester.pumpAndSettle();
    final chaveDia = ValueKey('calendar-day-${dia.year}-${dia.month}-${dia.day}');
    if (find.byKey(chaveDia).evaluate().isNotEmpty) {
      await tester.tap(find.byKey(chaveDia));
      await tester.pumpAndSettle();
    }
    final itens = tester.widgetList<ItemAgendamento>(find.byType(ItemAgendamento)).toList();
    expect(itens.map((item) => item.agendamento.horario), ['12:00', '15:00']);
    expect(find.text('Cancelado'), findsNothing);
    expect(find.text('Concluído'), findsNothing);
    expect(find.text('Outro dia'), findsNothing);
    await tester.tap(find.text('Hemograma'));
    await tester.pumpAndSettle();
    expect(find.byType(DetalhesAgendamentoVeterinariaPage), findsOneWidget);
    expect(find.text(usuario.nome), findsOneWidget);
    expect(find.text('Max'), findsOneWidget);
    expect(find.text('Hemograma, Antirrábica'), findsOneWidget);
    expect(find.text('4,5 kg'), findsOneWidget);
    expect(find.text('Poodle'), findsOneWidget);
    await tester.ensureVisible(find.text('Rua Exemplo, 123'));
    expect(find.text('Rua Exemplo, 123'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Informações de atendimento'),
      200,
      scrollable: find.descendant(
        of: find.byType(DetalhesAgendamentoVeterinariaPage),
        matching: find.byType(Scrollable),
      ),
    );
    expect(find.text('Informações de atendimento'), findsOneWidget);
    await tester.tap(find.byTooltip('Voltar'));
    await tester.pumpAndSettle();
    expect(find.byType(DetalhesAgendamentoVeterinariaPage), findsNothing);
    expect(find.text('Hemograma'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('falha ao carregar é apresentada com opção de repetir', (tester) async {
    await tester.pumpWidget(MaterialApp(home: Scaffold(
      body: AgendamentosVeterinariaPage(
        agendamentoRepository: _RepositorioComErro(),
        petRepository: InMemoryPetRepository(),
        usuarioRepository: InMemoryUsuarioRepository(),
      ),
    )));
    await tester.pumpAndSettle();
    expect(find.text('Não foi possível carregar os agendamentos.'), findsOneWidget);
    expect(find.text('Tentar novamente'), findsOneWidget);
    await tester.tap(find.text('Tentar novamente'));
    await tester.pumpAndSettle();
    expect(find.text('Não foi possível carregar os agendamentos.'), findsOneWidget);
  });
}
