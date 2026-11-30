import 'package:flutter/material.dart';
import 'package:flutter_inset_shadow/flutter_inset_shadow.dart' as inset;
import 'package:flutter_vethome/pages/perfil_page.dart';
import 'package:flutter_vethome/pages/configuracoes_page.dart';
import 'package:flutter_vethome/pages/login_page.dart';
import 'package:flutter_vethome/pages_veterinaria/agendamentos_veterinaria_page.dart';
import 'package:flutter_vethome/pages_veterinaria/historico_veterinaria_page.dart';
import 'package:flutter_vethome/pages_veterinaria/contato_veterinaria_page.dart';
import 'package:flutter_vethome/repositories/agendamento_repository.dart';
import 'package:flutter_vethome/repositories/contato_repository.dart';
import 'package:flutter_vethome/repositories/pet_repository.dart';
import 'package:flutter_vethome/repositories/usuario_repository.dart';
import 'package:flutter_vethome/repositories/veterinaria_repository.dart';
import 'package:flutter_vethome/themes/vet_cores.dart';
import 'package:flutter_vethome/widgets/circulo_clicavel.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class MenuVeterinariaPage extends StatefulWidget {
  const MenuVeterinariaPage({
    super.key,
    required this.veterinariaId,
    required this.veterinariaRepository,
    this.agendamentoRepository,
    this.petRepository,
    this.usuarioRepository,
    this.contatoRepository,
    this.onSair,
    this.loginBuilder,
    this.storageClient,
  });

  final String veterinariaId;
  final VeterinariaRepository veterinariaRepository;
  final AgendamentoRepository? agendamentoRepository;
  final PetRepository? petRepository;
  final UsuarioRepository? usuarioRepository;
  final ContatoStore? contatoRepository;
  final Future<void> Function()? onSair;
  final WidgetBuilder? loginBuilder;
  final SupabaseClient? storageClient;

  @override
  State<MenuVeterinariaPage> createState() => _MenuVeterinariaPageState();
}

class _MenuVeterinariaPageState extends State<MenuVeterinariaPage> {
  int _indice = 0;
  bool _atualizandoPerfil = false;
  static const _rotulos = [
    'Perfil',
    'Contato',
    'Agendamentos',
    'Configurações',
  ];
  static const _icones = [
    Icons.person,
    Icons.call,
    Icons.calendar_month,
    Icons.settings,
  ];

  Future<void> _selecionar(int indice) async {
    setState(() => _indice = indice);
    if (_atualizandoPerfil) return;
    _atualizandoPerfil = true;
    try {
      await widget.veterinariaRepository.atualizar();
      if (mounted) setState(() {});
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Não foi possível atualizar o perfil. Verifique a conexão.'),
        ));
      }
    } finally {
      _atualizandoPerfil = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VetCores.rosaFundo,
      body: IndexedStack(
        index: _indice,
        children: [
          PerfilPage(
            veterinariaId: widget.veterinariaId,
            veterinariaRepository: widget.veterinariaRepository,
            storageClient: widget.storageClient,
          ),
          ContatoVeterinariaPage(
            contatoRepository: widget.contatoRepository,
            ativo: _indice == 1,
          ),
          AgendamentosVeterinariaPage(
            ativo: _indice == 2,
            agendamentoRepository:
                widget.agendamentoRepository ??
                InMemoryAgendamentoRepository.instance,
            petRepository:
                widget.petRepository ?? InMemoryPetRepository.instance,
            usuarioRepository:
                widget.usuarioRepository ?? InMemoryUsuarioRepository.instance,
          ),
          ConfiguracoesPage(
            mostrarEnderecos: false,
            usuarioRepository: widget.usuarioRepository,
            agendamentoRepository: widget.agendamentoRepository,
            petRepository: widget.petRepository,
            onSair: widget.onSair,
            historicoBuilder: (_) => HistoricoVeterinariaPage(
              agendamentoRepository:
                  widget.agendamentoRepository ??
                  InMemoryAgendamentoRepository.instance,
              petRepository:
                  widget.petRepository ?? InMemoryPetRepository.instance,
            ),
            loginBuilder: widget.loginBuilder ??
                (_) => LoginPage(
                  usuarioRepository: widget.usuarioRepository,
                  veterinariaRepository: widget.veterinariaRepository,
                ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          height: 75,
          margin: const EdgeInsets.fromLTRB(10, 0, 10, 17),
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
          decoration: inset.BoxDecoration(
            color: const Color(0xFFD9A4A5),
            borderRadius: BorderRadius.circular(20),
            boxShadow: const [
              inset.BoxShadow(
                color: Color.fromARGB(55, 70, 40, 41),
                blurRadius: 1,
                offset: Offset(2, 3),
                inset: true,
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(
              _icones.length,
              (index) => CirculoClicavel(
                icone: _icones[index],
                tooltip: _rotulos[index],
                selecionado: _indice == index,
                onPressed: () => _selecionar(index),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
