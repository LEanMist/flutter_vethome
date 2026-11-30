import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_vethome/services/autenticacao_supabase.dart';
import 'package:flutter_vethome/themes/vet_cores.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CadastroCredenciaisPage extends StatefulWidget {
  const CadastroCredenciaisPage({
    super.key,
    required this.autenticacao,
    required this.entradaOnlineBuilder,
  });

  final AutenticacaoSupabase autenticacao;
  final WidgetBuilder entradaOnlineBuilder;

  @override
  State<CadastroCredenciaisPage> createState() =>
      _CadastroCredenciaisPageState();
}

class _CadastroCredenciaisPageState extends State<CadastroCredenciaisPage> {
  final _email = TextEditingController();
  final _senha = TextEditingController();
  final _confirmacao = TextEditingController();
  final _codigo = TextEditingController();
  bool _enviando = false;
  bool _aguardandoCodigo = false;

  @override
  void dispose() {
    _email.dispose();
    _senha.dispose();
    _confirmacao.dispose();
    _codigo.dispose();
    super.dispose();
  }

  void _mostrarMensagem(String mensagem) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(mensagem)));
  }

  String _mensagemErroCadastro(AuthException erro) {
    switch (erro.code) {
      case 'user_already_exists':
      case 'email_exists':
        return 'Este e-mail já possui uma conta. Tente entrar.';
      case 'over_email_send_rate_limit':
        return 'O Supabase atingiu o limite de envio de e-mails. Aguarde e tente novamente.';
      case 'signup_disabled':
        return 'O cadastro de novas contas está desativado no Supabase.';
      case 'email_provider_disabled':
        return 'O provedor de e-mail está desativado no Supabase.';
      case 'weak_password':
        return 'O Supabase considerou a senha muito fraca. Escolha outra senha.';
    }

    if (erro.message.toLowerCase().contains(
      'error sending confirmation email',
    )) {
      return 'O Supabase não conseguiu enviar o e-mail de confirmação. Verifique o SMTP e o template “Confirm signup” no painel.';
    }

    final codigo = erro.code == null ? '' : ' (${erro.code})';
    final detalhe = erro.message.trim();
    return detalhe.isEmpty
        ? 'Falha no cadastro pelo Supabase$codigo.'
        : 'Falha no cadastro pelo Supabase$codigo: $detalhe';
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
      erro =
          'Use 8 caracteres ou mais, com letras maiúsculas, minúsculas e números.';
    } else if (senha != _confirmacao.text) {
      erro = 'As senhas não coincidem.';
    }
    if (erro != null) {
      _mostrarMensagem(erro);
      return;
    }
    setState(() => _enviando = true);
    try {
      await widget.autenticacao.cadastrarCredenciais(email, senha);
      if (!mounted) return;
      setState(() {
        _aguardandoCodigo = true;
        _codigo.clear();
      });
    } on AuthException catch (erro) {
      if (mounted) _mostrarMensagem(_mensagemErroCadastro(erro));
    } on StateError catch (erro) {
      if (mounted) _mostrarMensagem(erro.message.toString());
    } on Exception catch (erro) {
      if (mounted) {
        _mostrarMensagem('Não foi possível conectar ao Supabase: $erro');
      }
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  Future<void> _confirmarCodigo() async {
    if (_enviando) return;
    final codigo = _codigo.text.trim();
    if (!RegExp(r'^\d{6}$').hasMatch(codigo)) {
      _mostrarMensagem('Informe o código de 6 dígitos enviado por e-mail.');
      return;
    }
    setState(() => _enviando = true);
    try {
      await widget.autenticacao.confirmarCodigoCadastro(_email.text, codigo);
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: widget.entradaOnlineBuilder),
        (_) => false,
      );
    } on AuthException {
      if (mounted) {
        _mostrarMensagem(
          'Código inválido ou expirado. Confira e tente novamente.',
        );
      }
    } catch (_) {
      if (mounted) {
        _mostrarMensagem(
          'Não foi possível verificar o código. Confira sua conexão e tente novamente.',
        );
      }
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  Future<void> _reenviarCodigo() async {
    if (_enviando) return;
    setState(() => _enviando = true);
    try {
      await widget.autenticacao.reenviarCodigoCadastro(_email.text);
      if (mounted) {
        _mostrarMensagem('Um novo código foi enviado para seu e-mail.');
      }
    } on AuthException {
      if (mounted) {
        _mostrarMensagem(
          'Não foi possível reenviar o código. Aguarde e tente novamente.',
        );
      }
    } catch (_) {
      if (mounted) {
        _mostrarMensagem(
          'Não foi possível reenviar o código. Tente novamente.',
        );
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
      title: Text(
        'Cadastro',
        style: GoogleFonts.comfortaa(color: VetCores.marrom),
      ),
    ),
    body: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 450),
          child: Column(
            children: [
              if (_aguardandoCodigo) ...[
                Text(
                  'Enviamos um código de 6 dígitos para ${_email.text.trim()}. '
                  'Digite-o para confirmar seu e-mail e continuar o cadastro.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                TextField(
                  controller: _codigo,
                  enabled: !_enviando,
                  autofocus: true,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(6),
                  ],
                  onSubmitted: (_) => _confirmarCodigo(),
                  decoration: const InputDecoration(
                    labelText: 'Código de confirmação',
                    counterText: '',
                  ),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _enviando ? null : _confirmarCodigo,
                  style: FilledButton.styleFrom(
                    backgroundColor: VetCores.marrom,
                  ),
                  child: Text(
                    _enviando ? 'Verificando...' : 'Confirmar código',
                  ),
                ),
                TextButton(
                  onPressed: _enviando ? null : _reenviarCodigo,
                  child: const Text('Reenviar código'),
                ),
              ] else ...[
                const Text('Cadastre seu e-mail e senha para continuar.'),
                const SizedBox(height: 24),
                TextField(
                  controller: _email,
                  enabled: !_enviando,
                  keyboardType: TextInputType.emailAddress,
                  inputFormatters: [
                    FilteringTextInputFormatter.deny(RegExp(r'\s')),
                  ],
                  decoration: const InputDecoration(labelText: 'E-mail'),
                ),
                TextField(
                  controller: _senha,
                  enabled: !_enviando,
                  obscureText: true,
                  inputFormatters: [
                    FilteringTextInputFormatter.deny(RegExp(r'\s')),
                  ],
                  decoration: const InputDecoration(labelText: 'Senha'),
                ),
                TextField(
                  controller: _confirmacao,
                  enabled: !_enviando,
                  obscureText: true,
                  inputFormatters: [
                    FilteringTextInputFormatter.deny(RegExp(r'\s')),
                  ],
                  decoration: const InputDecoration(
                    labelText: 'Confirmar senha',
                  ),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _enviando ? null : _cadastrar,
                  style: FilledButton.styleFrom(
                    backgroundColor: VetCores.marrom,
                  ),
                  child: Text(_enviando ? 'Enviando...' : 'Enviar código'),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}
