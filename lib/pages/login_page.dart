import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_vethome/pages/cadastro_page.dart';
import 'package:flutter_vethome/pages/cadastro_credenciais_page.dart';
import 'package:flutter_vethome/services/autenticacao_supabase.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_vethome/repositories/usuario_repository.dart';
import 'package:flutter_vethome/repositories/veterinaria_repository.dart';
import 'package:flutter_vethome/pages_veterinaria/menu_veterinaria_page.dart';
import 'package:flutter_vethome/themes/vet_cores.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_inset_shadow/flutter_inset_shadow.dart' as inset_shadow;
import 'menu_page.dart';
import 'package:flutter_vethome/widgets/circulo_clicavel.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({
    super.key,
    this.usuarioRepository,
    this.veterinariaRepository,
    this.autenticacao,
    this.entradaOnlineBuilder,
    this.configurarPersistencia,
  }) : assert((autenticacao == null) == (entradaOnlineBuilder == null));

  final UsuarioRepository? usuarioRepository;
  final VeterinariaRepository? veterinariaRepository;
  final AutenticacaoSupabase? autenticacao;
  final WidgetBuilder? entradaOnlineBuilder;
  final Future<void> Function(bool)? configurarPersistencia;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _senhaController = TextEditingController();

  UsuarioRepository get _repository =>
      widget.usuarioRepository ?? InMemoryUsuarioRepository.instance;

  bool esconderSenha = true;
  bool lembrarDeMim = false;
  bool _entrando = false;

  @override
  void dispose() {
    _emailController.dispose();
    _senhaController.dispose();
    super.dispose();
  }

  void mostrarMensagem(String mensagem) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(mensagem)));
  }

  Future<void> entrar() async {
    if (_entrando) return;
    final email = _emailController.text.trim();
    final senha = _senhaController.text;
    if (email.isEmpty || senha.isEmpty) {
      mostrarMensagem('Informe seu e-mail e sua senha.');
      return;
    }

    final autenticacao = widget.autenticacao;
    if (autenticacao != null) {
      setState(() => _entrando = true);
      try {
        await widget.configurarPersistencia?.call(lembrarDeMim);
        await autenticacao.entrar(email, senha);
        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: widget.entradaOnlineBuilder!),
        );
      } on AuthException catch (error) {
        if (mounted) {
          mostrarMensagem(error.code == 'email_not_confirmed'
              ? 'Confirme seu e-mail antes de entrar.'
              : 'Não foi possível entrar. Verifique o e-mail e a senha.');
        }
      } catch (_) {
        if (mounted) {
          mostrarMensagem('Não foi possível conectar. Tente novamente.');
        }
      } finally {
        if (mounted) setState(() => _entrando = false);
      }
      return;
    }

    final veterinarias =
        widget.veterinariaRepository ?? InMemoryVeterinariaRepository.instance;
    if (veterinarias != null && veterinarias.correspondeEmail(email)) {
      final veterinaria = veterinarias.autenticar(email, senha);
      if (veterinaria == null) {
        mostrarMensagem('E-mail ou senha inválidos.');
        return;
      }
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => MenuVeterinariaPage(
            veterinariaId: veterinaria.id,
            veterinariaRepository: veterinarias,
            usuarioRepository: _repository,
          ),
        ),
      );
      return;
    }

    final usuario = _repository.autenticar(email, senha);
    if (usuario == null) {
      mostrarMensagem('E-mail ou senha inválidos.');
      return;
    }

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => MenuPage(
          usuarioRepository: _repository,
          usuarioId: usuario.id,
        ),
      ),
    );
  }

  void abrirInformacoesCadastro() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => widget.autenticacao == null
            ? InformacoesCadastroPage(usuarioRepository: _repository)
            : CadastroCredenciaisPage(
                autenticacao: widget.autenticacao!,
                entradaOnlineBuilder: widget.entradaOnlineBuilder!,
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VetCores.rosaFundo,
      body: LayoutBuilder(
      builder: (context, constraints) {
        final bool compacto =
            constraints.maxWidth < 500 || constraints.maxHeight < 700;
        final double tamanhoLogo = compacto ? 140.0 : 160.0;
        final double espacamentoCampos = compacto ? 10.0 : 20.0;
        final double alturaBotao = compacto ? 56.0 : 70.0;
        final double larguraBotao = compacto ? 300.0 : 400.0;
        final double fonteBotao = compacto ? 15.0 : 18.0;
        final double deslocamentoForma = compacto ? 35.0 : 24.0;
        final double alturacampos = compacto ? 43.0 : 60.0;
        final double larguraCampos = compacto ? 240.0 : 270.0;

        return SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400,),
              child: Column(
                children: [
                  SizedBox(
                    height: MediaQuery.paddingOf(context).top +
                        (compacto ? 53 : 60),
                  ),
                  SizedBox(
                    width: double.infinity,
                    child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Positioned.fill(
                            child: Transform.translate(
                              offset: Offset(0, deslocamentoForma),
                              child: CustomPaint(
                                painter: FormaLoginPainter(),
                              ),
                            ),
                          ),
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(
                                height: compacto ? 220 : 300,
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    Positioned(
                                      top: 0,
                                      child: _pata(compacto ? 0.64 : 1.1),
                                    ),
                                    Positioned(
                                      bottom: 1,
                                      child: Container(
                                        decoration: const BoxDecoration(
                                          shape: BoxShape.circle,
                                        ),
                                        clipBehavior: Clip.antiAlias,
                                        child: Image.asset(
                                          'assets/imagens/VetHome_logo_1.jpg',
                                          width: tamanhoLogo,
                                          fit: BoxFit.contain,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              SizedBox(height: compacto ? 2 : 26),

                              Center(
                                child: _CampoLogin(
                                  width: larguraCampos,
                                  height: alturacampos,
                                  compacto: compacto,
                                  controller: _emailController,
                                  titulo: 'E-mail',
                                  icone: Icons.person,
                                  keyboardType: TextInputType.emailAddress,
                                ),
                              ),

                              SizedBox(height: espacamentoCampos),

                              Center(
                                child: _CampoLogin(
                                  width: larguraCampos,
                                  height: alturacampos,
                                  compacto: compacto,
                                  controller: _senhaController,
                                  titulo: 'Senha',
                                  icone: Icons.lock,
                                  obscureText: esconderSenha,
                                  onVisibilityToggle: () {
                                    setState(() {
                                      esconderSenha = !esconderSenha;
                                    });
                                  },
                                ),
                              ),
                              SizedBox(height: espacamentoCampos),
                              Center(
                                child: SizedBox(
                                  width: compacto ? 240 : 300,
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            SizedBox(
                                              width: 28,
                                              height: 28,
                                              child: Transform.scale(
                                                scale: 0.75,
                                                child: Checkbox(
                                                  value: lembrarDeMim,
                                                  onChanged: (selecionado) {
                                                    setState(() {
                                                      lembrarDeMim =
                                                          selecionado ??
                                                          false;
                                                    });
                                                  },
                                                  shape:
                                                      const CircleBorder(),
                                                  activeColor: VetCores.marrom,
                                                  checkColor: VetCores.branco,
                                                  materialTapTargetSize:
                                                      MaterialTapTargetSize
                                                          .shrinkWrap,
                                                  visualDensity:
                                                      VisualDensity.compact,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 2),
                                            Flexible(
                                              child: Text(
                                                'Lembre de mim',
                                                maxLines: 1,
                                                overflow:
                                                    TextOverflow.ellipsis,
                                                style: GoogleFonts.montserratAlternates(
                                                  color: VetCores.marrom,
                                                  fontWeight: FontWeight.w500,
                                                  fontSize: 9,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Expanded(
                                        child: Align(
                                          alignment: Alignment.centerRight,
                                          child: TextButton(
                                            onPressed: () {},
                                            style: TextButton.styleFrom(
                                              padding: EdgeInsets.zero,
                                              minimumSize: Size.zero,
                                              tapTargetSize:
                                                  MaterialTapTargetSize
                                                      .shrinkWrap,
                                            ),
                                            child: FittedBox(
                                              fit: BoxFit.scaleDown,
                                              child: Text(
                                                'Esqueceu a senha?',
                                                maxLines: 1,
                                                style: GoogleFonts.montserratAlternates(
                                                  color: VetCores.marrom,
                                                  fontWeight: FontWeight.w500,
                                                  fontSize: 9,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    SizedBox(height: compacto ? 50 : 50),

                    Center(
                      child: Container(
                        width: larguraBotao,
                        height: alturaBotao,
                        decoration: const inset_shadow.BoxDecoration(
                          borderRadius: BorderRadius.all(
                            Radius.circular(80),
                          ),
                          boxShadow: [
                            inset_shadow.BoxShadow(
                              color: VetCores.sombra,
                              blurRadius: 1,
                              offset: Offset(2, 2),
                            ),
                          ],
                        ),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            TextButton(
                              onPressed: entrar,
                              style: TextButton.styleFrom(
                                backgroundColor: VetCores.marrom,
                                foregroundColor: VetCores.branco,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(80),
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    'Entrar',
                                    style: GoogleFonts.montserratAlternates(
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                      fontSize: fonteBotao,
                                    ),
                                  ),
                                  const Padding(
                                    padding: EdgeInsets.only(left: 20),
                                    child: Icon(
                                      Icons.login,
                                      color: Colors.white,
                                      size: 30,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    SizedBox(height: compacto ? 40 : 30),

                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            height: 1.5,
                            color: VetCores.marrom50,
                          ),
                        ),

                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                          ),
                          child: Text(
                            'Ou continue com',
                            style: GoogleFonts.montserratAlternates(
                              color: VetCores.marrom75,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Container(
                            height: 1.5,
                            color: VetCores.marrom50,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 18),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CirculoClicavel(
                          imagem: 'assets/imagens/google_logo.png',
                          onPressed: () {},
                        ),

                        const SizedBox(width: 20),

                        CirculoClicavel(
                          imagem: 'assets/imagens/facebook_logo.png',
                          onPressed: () {},
                        ),

                        const SizedBox(width: 20),

                        CirculoClicavel(
                          imagem: 'assets/imagens/instagram_logo.png',
                          onPressed: () {},
                        ),
                      ],
                    ),
                    const SizedBox(height: 25),
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Ainda não possui uma conta? ',
                          style: GoogleFonts.montserratAlternates(
                            color: const Color(0xFF68442E),
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 11),
                        TextButton(
                          onPressed: abrirInformacoesCadastro,
                          style: TextButton.styleFrom(
                            padding: EdgeInsets.zero,
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: Text(
                            'CADASTRE-SE',
                            style: GoogleFonts.montserratAlternates(
                              color: const Color(0xFFC08081),
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],  
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _almofada({
    required double largura,
    required double altura,
    required double rotacao,
  }) {
    return Transform.rotate(
      angle: rotacao,
      child: Container(
        width: largura,
        height: altura,
        decoration:  inset_shadow.BoxDecoration(
          color: VetCores.rosaEscuro,
          borderRadius: BorderRadius.all(Radius.circular(50)),
          boxShadow: [
            inset_shadow.BoxShadow(
              color: VetCores.sombra,
              blurRadius: 1,
              offset: Offset(2, 2),
              inset: true,
            ),
          ],
        ),
      ),
    );
  }

  Widget _almofadaComContorno({
    required double largura,
    required double altura,
    required double rotacao,
    Key? key,
  }) {
    return Stack(
      alignment: Alignment.center,
      clipBehavior: Clip.none,
      children: [
        Transform.rotate(
          angle: rotacao,
          child: Container(
            key: key,
            width: largura + 18,
            height: altura + 18,
            decoration: inset_shadow.BoxDecoration(
              color: VetCores.rosaFundo,
              borderRadius: BorderRadius.circular(50),
              boxShadow: [
                inset_shadow.BoxShadow(
                  color: VetCores.sombra,
                  blurRadius: 1,
                  offset: Offset(2, 2),
                  inset: true,
                ),
              ],
            ),
          ),
        ),
        _almofada(largura: largura, altura: altura, rotacao: rotacao),
      ],
    );
  }

  Widget _pata(double escala) {
    return SizedBox(
      width: 370 * escala,
      height: 100 * escala,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          // Dedo superior esquerdo
          Positioned(
            top: -10 * escala,
            left: 60 * escala,
            child: _almofadaComContorno(
              key: const ValueKey('pata-dedo-superior-esquerdo'),
              largura: 60 * escala,
              altura: 90 * escala,
              rotacao: -0.25,
            ),
          ),

          // Dedo superior direito
          Positioned(
            top: -10 * escala,
            right: 60 * escala,
            child: _almofadaComContorno(
              key: const ValueKey('pata-dedo-superior-direito'),
              largura: 60 * escala,
              altura: 90 * escala,
              rotacao: 0.25,
            ),
          ),

          // Dedo inferior esquerdo
          Positioned(
            top: 100 * escala,
            left: -80 * escala,
            child: _almofadaComContorno(
              largura: 60 * escala,
              altura: 90 * escala,
              rotacao: -0.45,
            ),
          ),

          // Dedo inferior direito
          Positioned(
            top: 100 * escala,
            right: -80 * escala,
            child: _almofadaComContorno(
              largura: 60 * escala,
              altura: 90 * escala,
              rotacao: 0.45,
            ),
          ),
        ],
      ),
    );
  }
}

class _CampoLogin extends StatelessWidget {
  const _CampoLogin({
    required this.width,
    required this.height,
    required this.compacto,
    required this.controller,
    required this.titulo,
    required this.icone,
    this.keyboardType,
    this.obscureText = false,
    this.onVisibilityToggle,
  });

  final double width;
  final double height;
  final bool compacto;
  final TextEditingController controller;
  final String titulo;
  final IconData icone;
  final TextInputType? keyboardType;
  final bool obscureText;
  final VoidCallback? onVisibilityToggle;

  @override
  Widget build(BuildContext context) {
    final estilo = GoogleFonts.montserratAlternates(
      color: VetCores.marrom,
      fontWeight: FontWeight.w500,
      fontSize: compacto ? 15 : 16,
    );
    return SizedBox(
      width: width,
      height: height,
      child: Container(
        decoration: inset_shadow.BoxDecoration(
          color: VetCores.rosaEscuro25,
          borderRadius: BorderRadius.all(Radius.circular(80)),
          boxShadow: [
            inset_shadow.BoxShadow(
              color: VetCores.sombra,
              blurRadius: 1,
              offset: Offset(2, 2),
              inset: true,
            ),
          ],
        ),
        child: TextField(
          controller: controller,
          inputFormatters: [
            FilteringTextInputFormatter.deny(RegExp(r'\s')),
          ],
          keyboardType: keyboardType,
          obscureText: obscureText,
          style: estilo,
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.transparent,
            hintText: titulo,
            hintStyle: estilo,
            contentPadding: EdgeInsets.symmetric(
              vertical: compacto ? (onVisibilityToggle == null ? 10 : 12) : 20,
              horizontal: 18,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(80),
              borderSide: BorderSide.none,
            ),
           
            prefixIcon: Container(
              margin: EdgeInsets.only(left: 0, right: 8),
              width: compacto ? 42 : 54,
              height: compacto ? 42 : 54,
              decoration: inset_shadow.BoxDecoration(
                color: VetCores.rosaFundo,
                shape: BoxShape.circle,
                boxShadow: [
                  inset_shadow.BoxShadow(
                    color: VetCores.sombra,
                    blurRadius: 1,
                    offset: Offset(2, 1),
                    inset: true,
                  ),
                ],
              ),
              child: Icon(
                icone,
                color: VetCores.marrom50,
                size: compacto ? 30 : 40,
              ),
            ),
            suffixIcon: onVisibilityToggle == null
                ? null
                : IconButton(
                    onPressed: onVisibilityToggle,
                    color: VetCores.marrom,
                    icon: Icon(
                      obscureText ? Icons.visibility : Icons.visibility_off,
                    ),
                    tooltip: obscureText ? 'Mostrar senha' : 'Ocultar senha',
                  ),
          ),
        ),
      ),
    );
  }
}

class FormaLoginPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path();
    

    // Começa mais abaixo, com uma pequena curva arredondada entre as almofadas
    path.moveTo(size.width * 0.50, size.height * 0.12);

    // Curva superior esquerda
    path.cubicTo(
      size.width * 0.45,
      size.height * 0.12,
      size.width * 0.36,
      size.height * 0.12,
      size.width * 0.28,
      size.height * 0.24,
    );

    // Descida pelo lado esquerdo
    path.cubicTo(
      size.width * 0.20,
      size.height * 0.38,
      size.width * 0.20,
      size.height * 0.40,
      size.width * 0.07,
      size.height * 0.62,
    );

    // Curva inferior esquerda
    path.cubicTo(
      size.width * 0.01,
      size.height * 0.72,
      size.width * 0.02,
      size.height * 0.95,
      size.width * 0.20,
      size.height * 0.98,
    );

    // Parte inferior
    path.cubicTo(
      size.width * 0.40,
      size.height * 1.00,
      size.width * 0.80,
      size.height * 1.00,
      size.width * 0.86,
      size.height * 0.96,
    );

    // Curva inferior direita
    path.cubicTo(
      size.width * 0.92,
      size.height * 0.93,
      size.width * 1.03,
      size.height * 0.88,
      size.width * 0.97,
      size.height * 0.65,
    );

    // Subida pelo lado direito
    path.cubicTo(
      size.width * 0.89,
      size.height * 0.50,
      size.width * 0.80,
      size.height * 0.37,
      size.width * 0.73,
      size.height * 0.26,
    );

    // Curva superior direita
    path.cubicTo(
      size.width * 0.63,
      size.height * 0.12,
      size.width * 0.57,
      size.height * 0.12,
      size.width * 0.50,
      size.height * 0.12,
    );

    path.close();

    // Sombra externa
    final sombra = Paint()
      ..color = VetCores.sombra
      ..style = PaintingStyle.fill
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);

    canvas.drawPath(path.shift(const Offset(0, 5)), sombra);

    // Fundo da forma
    final fundo = Paint()
      ..color = const Color(0xFFFAD3D5)
      ..style = PaintingStyle.fill;

    canvas.drawPath(path, fundo);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    return false;
  }
}
