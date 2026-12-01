import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_vethome/services/autenticacao_supabase.dart';
import 'package:flutter_vethome/themes/vet_cores.dart';
import 'package:flutter_vethome/widgets/campo_cadastro.dart';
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
  bool _esconderSenha = true;
  bool _esconderConfirmacao = true;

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
    if (!RegExp(r'^\d{8}$').hasMatch(codigo)) {
      _mostrarMensagem('Informe o código de 8 dígitos enviado por e-mail.');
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
        style: GoogleFonts.comfortaa(
          color: VetCores.marrom,
          fontWeight: FontWeight.bold,
          fontSize: 30,
        ),
      ),
      centerTitle: true,
    ),
    body: LayoutBuilder(
      builder: (context, constraints) {
        final compacto =
            constraints.maxWidth < 500 || constraints.maxHeight < 700;
        final altura = compacto ? 50.0 : 57.0;
        final largura = compacto ? 400.0 : 500.0;
        final tamanhoIcone = compacto ? 52.0 : 58.0;
        final tamanhoIconeInterno = compacto ? 28.0 : 35.0;
        final fonteLabel = compacto ? 15.0 : 17.0;

        Widget cardCampos(List<Widget> campos) => Container(
          width: double.infinity,
          padding: EdgeInsets.symmetric(
            horizontal: compacto ? 10 : 16,
            vertical: compacto ? 16 : 22,
          ),
          decoration: BoxDecoration(
            color: const Color.fromRGBO(255, 255, 255, 0.2),
            borderRadius: BorderRadius.circular(35),
            border: Border.all(
              color: VetCores.rosaEscuro,
              width: 2.5,
            ),
          ),
          child: Column(children: campos),
        );

        Widget campo({
          required String titulo,
          required IconData icone,
          required TextEditingController controller,
          TextInputType? keyboardType,
          required List<TextInputFormatter> inputFormatters,
          bool obscureText = false,
          bool autofocus = false,
          TextInputAction? textInputAction,
          ValueChanged<String>? onSubmitted,
          Widget? suffixIcon,
        }) => CampoCadastro(
          titulo: titulo,
          icone: icone,
          altura: altura,
          largura: largura,
          tamanhoIcone: tamanhoIcone,
          tamanhoIconeInterno: tamanhoIconeInterno,
          fonteLabel: fonteLabel,
          controller: controller,
          enabled: !_enviando,
          linhaUnica: true,
          keyboardType: keyboardType,
          inputFormatters: inputFormatters,
          obscureText: obscureText,
          suffixIcon: suffixIcon,
          paddingTexto: suffixIcon == null
              ? null
              : EdgeInsets.only(left: tamanhoIcone + 12, right: 16),
          autofocus: autofocus,
          textInputAction: textInputAction,
          onSubmitted: onSubmitted,
        );

        return Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 450),
              child: Column(
                children: [
                  if (_aguardandoCodigo) ...[
                    Text(
                      'Enviamos um código de 8 dígitos para ${_email.text.trim()}',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.comfortaa(
                        color: VetCores.marrom,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    SizedBox(height: 20),
                    Text(
                      'Digite-o para confirmar seu e-mail e continuar o cadastro:',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.comfortaa(
                        color: VetCores.marrom,
                        fontWeight: FontWeight.w500,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 24),
                    cardCampos([
                      campo(
                        titulo: 'Código de confirmação',
                        icone: Icons.lock_outline,
                        controller: _codigo,
                        autofocus: true,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.done,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(8),
                        ],
                        onSubmitted: (_) => _confirmarCodigo(),
                      ),
                    ]),
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: _enviando ? null : _confirmarCodigo,
                      style: FilledButton.styleFrom(
                        backgroundColor: VetCores.marrom,
                        foregroundColor: VetCores.branco,
                      ),
                      child: Text(
                        _enviando ? 'Verificando...' : 'Confirmar código',
                        style: GoogleFonts.comfortaa(
                          color: VetCores.branco,
                          fontSize: compacto ? 16 : 18,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextButton(
                      onPressed: _enviando ? null : _reenviarCodigo,
                      style: TextButton.styleFrom(
                        foregroundColor: VetCores.marrom,
                      ),
                      child: Text(
                        'Reenviar código',
                        style: GoogleFonts.comfortaa(
                          color: VetCores.marrom,
                          fontSize: compacto ? 16 : 18,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ] else ...[
                    Text(
                      'Cadastre seu e-mail e senha para continuar.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.montserratAlternates(
                        color: VetCores.marrom,
                        fontSize: compacto ? 16 : 18,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 24),
                    cardCampos([
                      campo(
                        titulo: 'E-mail',
                        icone: Icons.email,
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        inputFormatters: [
                          FilteringTextInputFormatter.deny(RegExp(r'\s')),
                        ],
                      ),
                      SizedBox(height: compacto ? 7 : 10),
                      campo(
                        titulo: 'Senha',
                        icone: Icons.lock,
                        controller: _senha,
                        obscureText: _esconderSenha,
                        suffixIcon: IconButton(
                          onPressed: _enviando
                              ? null
                              : () => setState(
                                  () => _esconderSenha = !_esconderSenha,
                                ),
                          tooltip: _esconderSenha
                              ? 'Mostrar senha'
                              : 'Ocultar senha',
                          color: VetCores.marrom,
                          icon: Icon(
                            _esconderSenha
                                ? Icons.visibility
                                : Icons.visibility_off,
                                size: compacto ? 28 : 30,
                          ),
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.deny(RegExp(r'\s')),
                        ],
                      ),
                      SizedBox(height: compacto ? 7 : 10),
                      campo(
                        titulo: 'Confirmar senha',
                        icone: Icons.lock,
                        controller: _confirmacao,
                        obscureText: _esconderConfirmacao,
                        suffixIcon: IconButton(
                          onPressed: _enviando
                              ? null
                              : () => setState(
                                  () => _esconderConfirmacao =
                                      !_esconderConfirmacao,
                                ),
                          tooltip: _esconderConfirmacao
                              ? 'Mostrar confirmação de senha'
                              : 'Ocultar confirmação de senha',
                          color: VetCores.marrom,
                          icon: Icon(
                            _esconderConfirmacao
                                ? Icons.visibility
                                : Icons.visibility_off,
                                size: compacto ? 28 : 30,
                          ),
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.deny(RegExp(r'\s')),
                        ],
                      ),
                    ]),
                    SizedBox(height: 25),
                    FilledButton(
                      onPressed: _enviando ? null : _cadastrar,
                      style: FilledButton.styleFrom(
                        backgroundColor: VetCores.marrom,
                        foregroundColor: VetCores.branco,
                      ),
                      child: Text(
                        _enviando ? 'Enviando...' : 'Enviar código',
                        style: GoogleFonts.comfortaa(
                          color: VetCores.branco,
                          fontSize: compacto ? 18 : 20,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}
