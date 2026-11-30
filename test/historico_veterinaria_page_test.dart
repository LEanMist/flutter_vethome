import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_vethome/models/agendamento.dart';
import 'package:flutter_vethome/models/pet.dart';
import 'package:flutter_vethome/pages_veterinaria/historico_veterinaria_page.dart';
import 'package:flutter_vethome/repositories/agendamento_repository.dart';
import 'package:flutter_vethome/repositories/pet_repository.dart';
import 'package:flutter_vethome/widgets/cartao_historico_agendamento.dart';

void main() {
  testWidgets(
    'agrupa somente concluídos de todos os usuários por data e horário',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(500, 1400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final pets = InMemoryPetRepository();
      pets.save(_pet('p1', 'u1', 'Luna'));
      pets.save(_pet('p2', 'u2', 'Rex'));
      pets.delete('p2', 'u2');
      final repo = _RepositorioTeste([
        _agendamento('u1', 'p1', DateTime(2100, 1, 2), '15:00'),
        _agendamento('u2', 'p2', DateTime(2100, 1, 2), '09:00'),
        _agendamento('u1', 'p2', DateTime(2100, 1, 1), '10:00'),
        _agendamento('u2', 'ausente', DateTime(2100, 1, 1), '11:00'),
        _agendamento(
          'u1',
          'p1',
          DateTime(2100, 1, 2),
          '12:00',
          status: StatusAgendamento.ativo,
        ),
        _agendamento(
          'u1',
          'p1',
          DateTime(2100, 1, 2),
          '13:00',
          status: StatusAgendamento.cancelado,
        ),
      ]);

      await tester.pumpWidget(
        MaterialApp(
          home: HistoricoVeterinariaPage(
            agendamentoRepository: repo,
            petRepository: pets,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final cards = tester
          .widgetList<CartaoHistoricoAgendamento>(
            find.byType(CartaoHistoricoAgendamento),
          )
          .toList();
      expect(cards.map((card) => card.agendamento.horario), [
        '09:00',
        '15:00',
        '10:00',
        '11:00',
      ]);
      expect(cards.map((card) => card.pet), [
        'Rex',
        'Luna',
        'Pet não encontrado',
        'Pet não encontrado',
      ]);
      expect(find.text('02/01/2100'), findsNWidgets(3));
      expect(find.text('01/01/2100'), findsNWidgets(3));
      expect(find.text('Vacina'), findsNWidgets(4));
      expect(find.text('Rua Teste'), findsNWidgets(4));
      expect(find.text('12:00'), findsNothing);
      expect(find.text('13:00'), findsNothing);
      expect(find.text('Editar'), findsNothing);
      expect(find.text('Deletar'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('mostra erro e permite tentar novamente', (tester) async {
    final repo = _RepositorioTeste([])..falhar = true;
    await tester.pumpWidget(
      MaterialApp(
        home: HistoricoVeterinariaPage(
          agendamentoRepository: repo,
          petRepository: InMemoryPetRepository(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('Não foi possível carregar o histórico de agendamentos.'),
      findsOneWidget,
    );
    repo.falhar = false;
    await tester.tap(find.text('Tentar novamente'));
    await tester.pumpAndSettle();
    expect(
      find.text('Nenhum atendimento concluído encontrado.'),
      findsOneWidget,
    );
  });

  testWidgets('histórico permite rolar até os últimos atendimentos', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repo = _RepositorioTeste([
      for (var dia = 1; dia <= 8; dia++)
        _agendamento('u1', 'p1', DateTime(2100, 1, dia), '09:00'),
    ]);
    await tester.pumpWidget(
      MaterialApp(
        home: HistoricoVeterinariaPage(
          agendamentoRepository: repo,
          petRepository: InMemoryPetRepository(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(Scrollbar), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byWidgetPredicate(
        (widget) =>
            widget is CartaoHistoricoAgendamento &&
            widget.agendamento.data.day == 1,
      ),
      300,
      scrollable: find.descendant(
        of: find.byKey(const ValueKey('historico-veterinaria')),
        matching: find.byType(Scrollable),
      ),
    );
    expect(find.text('01/01/2100'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('inclui agendamento atualizado para concluído pelo repositório', (
    tester,
  ) async {
    var agora = DateTime.now();
    final data = DateTime(
      agora.year,
      agora.month,
      agora.day,
    ).add(const Duration(days: 3));
    final repo = InMemoryAgendamentoRepository(agora: () => agora);
    await repo.save(
      _agendamento('u1', 'p1', data, '09:00', status: StatusAgendamento.ativo),
    );
    agora = data.add(const Duration(hours: 10));
    await tester.pumpWidget(
      MaterialApp(
        home: HistoricoVeterinariaPage(
          agendamentoRepository: repo,
          petRepository: InMemoryPetRepository(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('09:00'), findsOneWidget);
    expect(find.text('Pet não encontrado'), findsOneWidget);
  });
}

Pet _pet(String id, String usuarioId, String nome) => Pet(
  id: id,
  usuarioId: usuarioId,
  tipo: PetType.cachorro,
  nome: nome,
  genero: PetGenero.femea,
  peso: 4,
  dataNascimento: DateTime(2020),
  raca: 'Sem raça definida',
);

Agendamento _agendamento(
  String usuarioId,
  String petId,
  DateTime data,
  String horario, {
  StatusAgendamento status = StatusAgendamento.concluido,
}) => Agendamento(
  usuarioId: usuarioId,
  petId: petId,
  data: data,
  horario: horario,
  servicos: const [
    ServicoAgendamento(
      id: '1',
      categoria: CategoriaServico.vacinas,
      nome: 'Vacina',
    ),
  ],
  convenio: ConvenioAgendamento.particular,
  endereco: 'Rua Teste',
  status: status,
);

class _RepositorioTeste extends InMemoryAgendamentoRepository {
  _RepositorioTeste(this.agendamentos);

  final List<Agendamento> agendamentos;
  bool falhar = false;

  @override
  Future<List<Agendamento>> findAll() async {
    if (falhar) throw StateError('Falha ao carregar');
    return agendamentos;
  }
}
