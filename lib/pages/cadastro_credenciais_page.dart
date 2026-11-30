import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_vethome/services/autenticacao_supabase.dart';
import 'package:flutter_vethome/themes/vet_cores.dart';
import 'package:google_fonts/google_fonts.dart';

class CadastroCredenciaisPage extends StatefulWidget {
  const CadastroCredenciaisPage({super.key, required this.autenticacao});

  final AutenticacaoSupabase autenticacao;

  @override
  State<CadastroCredenciaisPage> createState() => _CadastroCredenciaisPageState();
}

class _CadastroCredenciaisPageState extends State<CadastroCredenciaisPage> {
  final _email = TextEditingController();
  final _senha = TextEditingController();
  final _confirmacao = TextEditingController();
  bool _enviando = false;

  @override
  void dispose() {
    _email.dispose();
    _senha.dispose();
    _confirmacao.dispose();
    super.dispose();
  }

  Future<void> _cadastrar() async {
    if (_enviando) return;
    final email = _email.text.trim();
    final senha = _senha.text;
    String? erro;
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      erro = 'Informe um e-mail válido.';
    } else if (senha.length < 8 ||
        !RegExp(r'[a-z]').hasMatch(senha) ||
        !RegExp(r'[A-Z]').hasMatch(senha) ||
        !RegExp(r'\d').hasMatch(senha)) {
      erro = 'Use 8 caracteres ou mais, com letras maiúsculas, minúsculas e números.';
    } else if (senha != _confirmacao.text) {
      erro = 'As senhas não coincidem.';
    }
    if (erro != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(erro)));
      return;
    }
    setState(() => _enviando = true);
    try {
      await widget.autenticacao.cadastrarCredenciais(email, senha);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Confirme seu e-mail'),
          content: const Text(
            'Se o cadastro puder ser concluído, você receberá um e-mail de '
            'confirmação. Depois de confirmar, entre para preencher seus dados.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Não foi possível iniciar o cadastro. Tente novamente.'),
        ));
      }
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: VetCores.rosaFundo,
    appBar: AppBar(
      backgroundColor: VetCores.rosaFundo,
      title: Text('Cadastro', style: GoogleFonts.comfortaa(color: VetCores.marrom)),
    ),
    body: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 450),
          child: Column(
            children: [
              const Text('Cadastre seu e-mail e confirme-o para continuar.'),
              const SizedBox(height: 24),
              TextField(
                controller: _email,
                enabled: !_enviando,
                keyboardType: TextInputType.emailAddress,
                inputFormatters: [FilteringTextInputFormatter.deny(RegExp(r'\s'))],
                decoration: const InputDecoration(labelText: 'E-mail'),
              ),
              TextField(
                controller: _senha,
                enabled: !_enviando,
                obscureText: true,
                inputFormatters: [FilteringTextInputFormatter.deny(RegExp(r'\s'))],
                decoration: const InputDecoration(labelText: 'Senha'),
              ),
              TextField(
                controller: _confirmacao,
                enabled: !_enviando,
                obscureText: true,
                inputFormatters: [FilteringTextInputFormatter.deny(RegExp(r'\s'))],
                decoration: const InputDecoration(labelText: 'Confirmar senha'),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _enviando ? null : _cadastrar,
                style: FilledButton.styleFrom(backgroundColor: VetCores.marrom),
                child: Text(_enviando ? 'Enviando...' : 'Cadastrar'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
