import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_vethome/models/usuario.dart';
import 'package:flutter_vethome/models/veterinaria.dart';
import 'package:flutter_vethome/pages/login_page.dart';
import 'package:flutter_vethome/pages/menu_page.dart';
import 'package:flutter_vethome/pages_veterinaria/menu_veterinaria_page.dart';
import 'package:flutter_vethome/pages_veterinaria/historico_veterinaria_page.dart';
import 'package:flutter_vethome/repositories/usuario_repository.dart';
import 'package:flutter_vethome/repositories/veterinaria_repository.dart';
import 'package:flutter_vethome/widgets/circulo_clicavel.dart';

void main() {
  late InMemoryVeterinariaRepository veterinarias;
  late InMemoryUsuarioRepository usuarios;

  setUp(() {
    veterinarias = InMemoryVeterinariaRepository(
      veterinaria: Veterinaria(
        id: 'vet-teste',
        nome: 'Veterinária Teste',
        email: 'vet@example.com',
        dataNascimento: DateTime(1995, 2, 5),
        genero: GeneroUsuario.feminino,
        telefone: '11999999999',
      ),
      senha: 'exemplo',
    );
    usuarios = InMemoryUsuarioRepository(incluirUsuarioTeste: true);
  });

  Future<void> abrirLogin(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: LoginPage(
          usuarioRepository: usuarios,
          veterinariaRepository: veterinarias,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> entrar(WidgetTester tester, String email, String senha) async {
    await tester.enterText(find.byType(TextField).at(0), email);
    await tester.enterText(find.byType(TextField).at(1), senha);
    await tester.tap(find.text('Entrar'));
    await tester.pumpAndSettle();
  }

  testWidgets('autentica veterinária e apresenta perfil e quatro abas', (
    tester,
  ) async {
    await abrirLogin(tester);
    await entrar(tester, 'VET@example.com', 'exemplo');
    expect(find.byType(MenuVeterinariaPage), findsOneWidget);
    expect(find.byType(MenuPage), findsNothing);
    expect(find.text('Veterinária Teste'), findsOneWidget);
    expect(find.text('05/02/1995'), findsOneWidget);
    expect(find.byType(CirculoClicavel), findsNWidgets(4));
    await tester.tap(find.byTooltip('Contato'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Contato indisponível'), findsOneWidget);
    await tester.tap(find.byTooltip('Configurações'));
    await tester.pumpAndSettle();
    expect(find.text('Tema do Aplicativo'), findsOneWidget);
    expect(find.text('Meus Endereços'), findsNothing);
    expect(find.text('Suporte'), findsOneWidget);
    await tester.tap(find.text('Tema do Aplicativo'));
    await tester.pumpAndSettle();
    expect(find.text('Modo escuro — em breve'), findsOneWidget);
    await tester.tap(find.text('Fechar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Suporte'));
    await tester.pumpAndSettle();
    expect(find.text('11 9793-8918'), findsOneWidget);
    await tester.tapAt(const Offset(5, 400));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Histórico'));
    await tester.pumpAndSettle();
    expect(find.byType(HistoricoVeterinariaPage), findsOneWidget);
    expect(
      find.text('Nenhum atendimento concluído encontrado.'),
      findsOneWidget,
    );
    await tester.tap(find.byTooltip('Voltar'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Agendamentos'));
    await tester.pumpAndSettle();
    expect(find.text('Nenhum agendamento ativo neste dia.'), findsOneWidget);
    await tester.tap(find.byTooltip('Perfil'));
    await tester.pumpAndSettle();
    expect(find.text('Veterinária Teste'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sair preserva o repositório veterinário para entrar novamente', (
    tester,
  ) async {
    await abrirLogin(tester);
    await entrar(tester, 'vet@example.com', 'exemplo');
    await tester.tap(find.byTooltip('Configurações'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sair'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sim'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsOneWidget);
    await entrar(tester, 'vet@example.com', 'exemplo');
    expect(find.byType(MenuVeterinariaPage), findsOneWidget);
  });

  testWidgets('senha errada não entra e conta comum continua funcionando', (
    tester,
  ) async {
    await abrirLogin(tester);
    await entrar(tester, 'vet@example.com', 'errada');
    expect(find.text('E-mail ou senha inválidos.'), findsOneWidget);
    expect(find.byType(MenuVeterinariaPage), findsNothing);
    await entrar(
      tester,
      InMemoryUsuarioRepository.usuarioTesteEmail,
      InMemoryUsuarioRepository.usuarioTesteSenha,
    );
    expect(find.byType(MenuPage), findsOneWidget);
    expect(find.byType(MenuVeterinariaPage), findsNothing);
  });

  testWidgets('edição do perfil veterinário é mantida sem alterar usuários', (
    tester,
  ) async {
    await abrirLogin(tester);
    await entrar(tester, 'vet@example.com', 'exemplo');
    await tester.ensureVisible(find.text('Mudar Nome de Perfil'));
    await tester.tap(find.text('Mudar Nome de Perfil'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Dra. Teste');
    await tester.tap(find.text('Confirmar'));
    await tester.pumpAndSettle();
    expect(find.text('Dra. Teste'), findsOneWidget);
    expect(veterinarias.findById('vet-teste')!.nome, 'Dra. Teste');
    expect(usuarios.findAll().single.nome, 'UsuarioTeste');
    expect(tester.takeException(), isNull);
  });
}
