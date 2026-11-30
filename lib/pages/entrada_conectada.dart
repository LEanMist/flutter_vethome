import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_vethome/pages/cadastro_page.dart';
import 'package:flutter_vethome/pages/login_page.dart';
import 'package:flutter_vethome/pages/menu_page.dart';
import 'package:flutter_vethome/pages_veterinaria/menu_veterinaria_page.dart';
import 'package:flutter_vethome/repositories/contato_repository.dart';
import 'package:flutter_vethome/repositories/supabase_agendamento_repository.dart';
import 'package:flutter_vethome/repositories/supabase_perfis_repository.dart';
import 'package:flutter_vethome/services/autenticacao_supabase.dart';
import 'package:flutter_vethome/services/sessao_local_storage.dart';
import 'package:flutter_vethome/themes/vet_cores.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class EntradaConectada extends StatefulWidget {
  const EntradaConectada({
    super.key,
    required this.autenticacao,
    required this.storage,
  });

  final AutenticacaoSupabase autenticacao;
  final SessaoLocalStorage storage;

  @override
  State<EntradaConectada> createState() => _EntradaConectadaState();
}

class _Dependencias {
  const _Dependencias({
    required this.tipo,
    required this.usuario,
    required this.pets,
    required this.veterinaria,
    required this.agendamentos,
    required this.vacinas,
    required this.contato,
  });

  final TipoContaSupabase tipo;
  final SupabaseUsuarioRepository usuario;
  final SupabasePetRepository pets;
  final SupabaseVeterinariaRepository veterinaria;
  final SupabaseAgendamentoRepository agendamentos;
  final SupabaseVacinaRepository vacinas;
  final ContatoRepository contato;
}

class _EntradaConectadaState extends State<EntradaConectada> {
  late Future<_Dependencias> _dados;
  late final StreamSubscription<AuthState> _authSubscription;
  bool _saindo = false;

  @override
  void initState() {
    super.initState();
    _dados = _carregar();
    _authSubscription = widget.autenticacao.client.auth.onAuthStateChange.listen(
      (estado) {
        if (estado.event == AuthChangeEvent.signedOut && !_saindo && mounted) {
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute<void>(builder: _login), (_) => false,
          );
        }
      },
      onError: (Object _, StackTrace _) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Falha ao verificar a sessão. Verifique a conexão.'),
          ));
        }
      },
    );
  }

  @override
  void dispose() {
    _authSubscription.cancel();
    super.dispose();
  }

  Future<_Dependencias> _carregar() async {
    final auth = widget.autenticacao;
    final tipo = await auth.tipoContaAtual();
    final client = auth.client;
    final usuarios = SupabaseUsuarioRepository(
      client,
      veterinaria: tipo == TipoContaSupabase.veterinaria,
    );
    final pets = SupabasePetRepository(client);
    final veterinaria = SupabaseVeterinariaRepository(client);
    await usuarios.atualizar();
    if (tipo != TipoContaSupabase.completarCadastro) {
      await pets.atualizar();
      if (tipo == TipoContaSupabase.veterinaria) {
        await veterinaria.atualizar();
      }
    }
    return _Dependencias(
      tipo: tipo,
      usuario: usuarios,
      pets: pets,
      veterinaria: veterinaria,
      agendamentos: SupabaseAgendamentoRepository(client),
      vacinas: SupabaseVacinaRepository(client),
      contato: ContatoRepository(client),
    );
  }

  Widget _login(BuildContext context) => LoginPage(
    autenticacao: widget.autenticacao,
    configurarPersistencia: widget.storage.configurar,
    entradaOnlineBuilder: (_) => EntradaConectada(
      autenticacao: widget.autenticacao,
      storage: widget.storage,
    ),
  );

  Future<void> _sair() async {
    _saindo = true;
    try {
      await widget.autenticacao.sair();
    } catch (_) {
      _saindo = false;
      rethrow;
    }
  }

  Future<void> _sairDoCadastro() async {
    await _sair();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: _login), (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<_Dependencias>(
    future: _dados,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const Scaffold(
          backgroundColor: VetCores.rosaFundo,
          body: Center(child: CircularProgressIndicator()),
        );
      }
      if (snapshot.hasError || !snapshot.hasData) {
        return Scaffold(
          backgroundColor: VetCores.rosaFundo,
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Não foi possível carregar sua conta.'),
                TextButton(
                  onPressed: () => setState(() => _dados = _carregar()),
                  child: const Text('Tentar novamente'),
                ),
                TextButton(
                  onPressed: () async {
                    try {
                      await _sair();
                      if (!context.mounted) return;
                      Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute<void>(builder: _login),
                        (_) => false,
                      );
                    } catch (_) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                          content: Text('Não foi possível sair. Tente novamente.'),
                        ));
                      }
                    }
                  },
                  child: const Text('Sair'),
                ),
              ],
            ),
          ),
        );
      }
      final dados = snapshot.requireData;
      final conta = widget.autenticacao.client.auth.currentUser;
      if (conta == null || conta.email == null) {
        return const Scaffold(
          body: Center(child: Text('Não foi possível identificar a conta.')),
        );
      }
      switch (dados.tipo) {
        case TipoContaSupabase.completarCadastro:
          return InformacoesCadastroPage(
            usuarioRepository: dados.usuario,
            emailAutenticado: conta.email,
            destinoOnlineBuilder: (_) => EntradaConectada(
              autenticacao: widget.autenticacao,
              storage: widget.storage,
            ),
            onSairOnline: _sairDoCadastro,
          );
        case TipoContaSupabase.usuario:
          return MenuPage(
            usuarioRepository: dados.usuario,
            usuarioId: conta.id,
            petRepository: dados.pets,
            agendamentoRepository: dados.agendamentos,
            vacinaRepository: dados.vacinas,
            contatoRepository: dados.contato,
            onSair: _sair,
            loginBuilder: _login,
            storageClient: widget.autenticacao.client,
          );
        case TipoContaSupabase.veterinaria:
          return MenuVeterinariaPage(
            veterinariaId: conta.id,
            veterinariaRepository: dados.veterinaria,
            usuarioRepository: dados.usuario,
            petRepository: dados.pets,
            agendamentoRepository: dados.agendamentos,
            contatoRepository: dados.contato,
            onSair: _sair,
            loginBuilder: _login,
            storageClient: widget.autenticacao.client,
          );
      }
    },
  );
}
