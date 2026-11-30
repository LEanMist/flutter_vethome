import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_vethome/models/agendamento.dart';
import 'package:flutter_vethome/models/pet.dart';
import 'package:flutter_vethome/models/vacina.dart';
import 'package:flutter_vethome/pages/pet_perfil_page.dart';
import 'package:flutter_vethome/pages/vacinacao_page.dart';
import 'package:flutter_vethome/repositories/agendamento_repository.dart';
import 'package:flutter_vethome/repositories/pet_repository.dart';
import 'package:flutter_vethome/repositories/vacina_repository.dart';

Agendamento _agendamento(
  DateTime data,
  StatusAgendamento status, {
  String petId = 'pet',
  String usuarioId = 'usuario',
  String servicoId = 'antirrabica',
}) => Agendamento(
  usuarioId: usuarioId,
  petId: petId,
  data: data,
  horario: '12:00',
  status: status,
  servicos: [ServicoAgendamento(
    id: servicoId,
    nome: 'Vacina',
    categoria: CategoriaServico.vacinas,
  )],
  convenio: ConvenioAgendamento.particular,
);

void main() {
  final hoje = DateTime(2026, 6, 22);
  const vacina = VacinaRegistrada(
    usuarioId: 'usuario',
    petId: 'pet',
    servicoId: 'antirrabica',
  );

  test('sem aplicação usa apenas o agendamento ativo correspondente', () {
    final agendamentos = [
      _agendamento(DateTime(2026, 6, 25), StatusAgendamento.ativo),
      _agendamento(DateTime(2026, 6, 23), StatusAgendamento.cancelado),
      _agendamento(DateTime(2026, 6, 23), StatusAgendamento.ativo, petId: 'outro'),
      _agendamento(DateTime(2026, 6, 23), StatusAgendamento.ativo, usuarioId: 'outro'),
      _agendamento(DateTime(2026, 6, 23), StatusAgendamento.ativo, servicoId: 'giardia'),
    ];
    final vazia = situacaoVacina(vacina, const [], agora: hoje);
    expect(vazia.status, StatusVacina.emBreve);
    expect(vazia.proximaEm, isNull);
    expect(vazia.aplicadaEm, isNull);
    final situacao = situacaoVacina(vacina, agendamentos, agora: hoje);
    expect(situacao.status, StatusVacina.emBreve);
    expect(situacao.proximaEm, DateTime(2026, 6, 25));
    expect(situacao.proximaAgendada, isTrue);
    expect(situacao.aplicadaEm, isNull);
  });

  test('aplicação concluída substitui data antiga e não inventa reforço', () {
    final registrada = VacinaRegistrada(
      usuarioId: 'usuario',
      petId: 'pet',
      servicoId: 'antirrabica',
      aplicadaEm: DateTime(2025, 6, 1),
      proximaEm: hoje,
      aplicacaoDaProxima: DateTime(2025, 6, 1),
    );
    final ativo = situacaoVacina(
      registrada,
      [_agendamento(hoje, StatusAgendamento.ativo)],
      agora: hoje,
    );
    expect(ativo.aplicadaEm, DateTime(2025, 6, 1));
    expect(ativo.proximaEm, hoje);
    expect(ativo.status, StatusVacina.emDia);
    final concluido = situacaoVacina(
      registrada,
      [_agendamento(hoje, StatusAgendamento.concluido)],
      agora: hoje,
    );
    expect(concluido.aplicadaEm, hoje);
    expect(concluido.proximaEm, isNull);
    expect(concluido.status, StatusVacina.aplicada);
  });

  test('data informada pode estar em dia ou atrasada e agendamento prevalece', () {
    final registrada = VacinaRegistrada(
      usuarioId: 'usuario',
      petId: 'pet',
      servicoId: 'antirrabica',
      aplicadaEm: DateTime(2025, 6, 22),
      proximaEm: hoje,
      aplicacaoDaProxima: DateTime(2025, 6, 22),
    );
    expect(situacaoVacina(registrada, [], agora: hoje).status, StatusVacina.emDia);
    expect(situacaoVacina(registrada, [], agora: hoje.add(const Duration(days: 1))).status, StatusVacina.atrasada);
    final agendada = situacaoVacina(
      registrada,
      [_agendamento(DateTime(2026, 7, 1), StatusAgendamento.ativo)],
      agora: hoje,
    );
    expect(agendada.proximaEm, DateTime(2026, 7, 1));
    expect(agendada.status, StatusVacina.emDia);
  });

  testWidgets('adiciona e exclui vacina pelo perfil sem excluir agendamento', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final pets = InMemoryPetRepository()..save(Pet(
      id: 'pet',
      usuarioId: 'usuario',
      tipo: PetType.cachorro,
      nome: 'Max',
      genero: PetGenero.macho,
      peso: 4,
      dataNascimento: DateTime(2020),
      raca: 'Poodle',
    ));
    final agendamentos = InMemoryAgendamentoRepository();
    final vacinaRepository = InMemoryVacinaRepository();
    final amanha = DateUtils.dateOnly(DateTime.now()).add(const Duration(days: 1));
    await agendamentos.save(_agendamento(amanha, StatusAgendamento.ativo));
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: PetPerfilPage(
      petId: 'pet',
      usuarioId: 'usuario',
      petRepository: pets,
      agendamentoRepository: agendamentos,
      vacinaRepository: vacinaRepository,
      onVoltar: () {},
    ))));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vacinações'));
    await tester.pumpAndSettle();
    expect(find.text('Nenhuma vacina adicionada.'), findsOneWidget);
    await tester.tap(find.text('Adicionar'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Antirrábica'),
      200,
      scrollable: find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.tap(find.text('Antirrábica'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();
    expect(find.text('Em breve'), findsOneWidget);
    expect(find.textContaining('(agendada)'), findsOneWidget);
    expect(find.textContaining('Aplicada:'), findsNothing);
    await tester.tap(find.text('Antirrábica'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Excluir vacina'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Excluir'));
    await tester.pumpAndSettle();
    expect(find.text('Nenhuma vacina adicionada.'), findsOneWidget);
    expect(await agendamentos.findByPetId('pet'), hasLength(1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('cards expandidos não têm divisórias e lista longa tem barra de rolagem', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final pet = Pet(
      id: 'pet',
      usuarioId: 'usuario',
      tipo: PetType.cachorro,
      nome: 'Max',
      genero: PetGenero.macho,
      peso: 4,
      dataNascimento: DateTime(2020),
      raca: 'Poodle',
    );
    final repository = InMemoryVacinaRepository();
    for (final servico in vacinasParaPet(pet.tipo)) {
      repository.save(VacinaRegistrada(
        usuarioId: 'usuario',
        petId: 'pet',
        servicoId: servico.id,
      ));
    }
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: VacinacaoPage(
          pet: pet,
          usuarioId: 'usuario',
          agendamentoRepository: InMemoryAgendamentoRepository(),
          vacinaRepository: repository,
          onVoltar: () {},
        ),
      ),
    ));
    await tester.pumpAndSettle();

    final card = find.byKey(const ValueKey('vacina-v8-v10'));
    await tester.tap(card);
    await tester.pumpAndSettle();
    final tile = tester.widget<ExpansionTile>(card);
    expect(tile.shape, const RoundedRectangleBorder());
    expect(find.text(descricaoVacina('v8-v10')), findsOneWidget);

    final scrollbar = tester.widget<Scrollbar>(find.byType(Scrollbar));
    expect(scrollbar.thumbVisibility, isTrue);
    expect(scrollbar.controller!.position.maxScrollExtent, greaterThan(0));
    await tester.drag(find.byType(ListView), const Offset(0, -250));
    await tester.pumpAndSettle();
    expect(scrollbar.controller!.position.pixels, greaterThan(0));
    expect(tester.takeException(), isNull);
  });
}
