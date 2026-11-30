import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_vethome/models/agendamento.dart';
import 'package:flutter_vethome/models/pet.dart';
import 'package:flutter_vethome/pages/historico_agendamento_page.dart';
import 'package:flutter_vethome/pages/menu_page.dart';
import 'package:flutter_vethome/repositories/agendamento_repository.dart';
import 'package:flutter_vethome/repositories/pet_repository.dart';
import 'package:flutter_vethome/repositories/usuario_repository.dart';
import 'package:flutter_vethome/widgets/botao_estilizado.dart';
import 'package:flutter_vethome/widgets/deletar.dart';
import 'package:flutter_vethome/widgets/editar_pet.dart';

Pet _pet(String usuarioId, {PetType tipo = PetType.gato, String? foto}) => Pet(
  id: 'pet-1',
  usuarioId: usuarioId,
  tipo: tipo,
  nome: 'Mimi',
  genero: PetGenero.femea,
  peso: 4.5,
  dataNascimento: DateTime(2020, 3, 5),
  raca: 'Siamês',
  fotoPerfilPath: foto,
);

Agendamento _agendamento(
  String usuarioId, {
  StatusAgendamento status = StatusAgendamento.ativo,
}) => Agendamento(
  usuarioId: usuarioId,
  petId: 'pet-1',
  data: DateUtils.dateOnly(DateTime.now()).add(const Duration(days: 1)),
  horario: '12:00',
  status: status,
  servicos: const [
    ServicoAgendamento(
      id: 'exame',
      categoria: CategoriaServico.exames,
      nome: 'Hemograma',
    ),
  ],
  convenio: ConvenioAgendamento.particular,
);

void main() {
  testWidgets('centraliza os botões com espaço entre eles', (tester) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    for (final largura in [390.0, 600.0]) {
      await tester.binding.setSurfaceSize(Size(largura, 900));
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Deletar(pet: _pet('usuario'), onDeletar: () async {}),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final dialogo = tester.getRect(find.byType(Dialog));
      final cancelar = tester.getRect(find.byType(BotaoEstilizado));
      final deletar = tester.getRect(
        find.widgetWithText(ElevatedButton, 'Deletar'),
      );
      expect(deletar.left - cancelar.right, closeTo(16, 0.1));
      expect((cancelar.left + deletar.right) / 2, closeTo(dialogo.center.dx, 0.1));
      expect(cancelar.center.dy, closeTo(deletar.center.dy, 0.1));
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('exibe silhueta ou foto e permite cancelar', (tester) async {
    var exclusoes = 0;
    Widget pagina(Pet pet) => MaterialApp(
      home: Scaffold(
        body: Deletar(pet: pet, onDeletar: () async => exclusoes++),
      ),
    );
    await tester.pumpWidget(pagina(_pet('usuario')));
    await tester.pumpAndSettle();
    expect(find.text('Mimi'), findsOneWidget);
    expect(find.textContaining('4,5 kg'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Image &&
            widget.image is AssetImage &&
            (widget.image as AssetImage).assetName ==
                'assets/imagens/GatoPreto.png',
      ),
      findsOneWidget,
    );

    await tester.pumpWidget(pagina(_pet('usuario', tipo: PetType.cachorro)));
    await tester.pumpAndSettle();
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Image &&
            widget.image is AssetImage &&
            (widget.image as AssetImage).assetName ==
                'assets/imagens/CachorroPreto.png',
      ),
      findsOneWidget,
    );
    final foto = File('assets\\imagens\\cachorro.png').absolute.path;
    await tester.pumpWidget(
      pagina(_pet('usuario', tipo: PetType.cachorro, foto: foto)),
    );
    await tester.pumpAndSettle();
    expect(
      find.byWidgetPredicate(
        (widget) => widget is Image && widget.image is FileImage,
      ),
      findsOneWidget,
    );
    expect(exclusoes, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('mantém a confirmação aberta quando a exclusão falha', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Deletar(
            pet: _pet('usuario'),
            onDeletar: () async => throw StateError('Falha ao consultar.'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Deletar'));
    await tester.pumpAndSettle();
    expect(find.text('Falha ao consultar.'), findsOneWidget);
    expect(find.text('Deletar'), findsOneWidget);
    expect(find.text('Cancelar'), findsOneWidget);
  });

  testWidgets('bloqueia ativo, permite cancelar e preserva histórico', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final usuarios = InMemoryUsuarioRepository(incluirUsuarioTeste: true);
    final usuarioId = usuarios.findAll().single.id!;
    final pets = InMemoryPetRepository()..save(_pet(usuarioId));
    final agendamentos = InMemoryAgendamentoRepository();
    final agendamento = await agendamentos.save(_agendamento(usuarioId));
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: const TextScaler.linear(0.8),
          ),
          child: child!,
        ),
        home: MenuPage(
          usuarioId: usuarioId,
          usuarioRepository: usuarios,
          petRepository: pets,
          agendamentoRepository: agendamentos,
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Mimi'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Detalhes'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Editar'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Excluir'));
    await tester.pumpAndSettle();
    expect(find.byType(Deletar), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(find.byType(EditarPet), findsOneWidget);
    expect(pets.findById('pet-1'), isNotNull);

    await tester.tap(find.text('Excluir'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Deletar'));
    await tester.pumpAndSettle();
    expect(
      find.text('Não é possível excluir um pet com agendamentos ativos.'),
      findsOneWidget,
    );
    expect(pets.findById('pet-1'), isNotNull);

    await agendamentos.save(
      agendamento.copyWith(status: StatusAgendamento.concluido),
    );
    await tester.tap(find.text('Deletar'));
    await tester.pumpAndSettle();
    expect(pets.findById('pet-1'), isNull);
    expect(pets.findByUsuarioId(usuarioId), isEmpty);
    expect(pets.findArchivedById('pet-1')!.nome, 'Mimi');
    expect(await agendamentos.findById(agendamento.id!), isNotNull);
    expect(find.text('Nenhum pet cadastrado ainda.'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      MaterialApp(
        home: HistoricoAgendamentoPage(
          usuarioId: usuarioId,
          usuarioRepository: usuarios,
          petRepository: pets,
          agendamentoRepository: agendamentos,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Mimi'), findsOneWidget);
    expect(find.text('Hemograma'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
