import 'package:supabase_flutter/supabase_flutter.dart';

enum TipoContaSupabase { usuario, veterinaria, completarCadastro }

class AutenticacaoSupabase {
  const AutenticacaoSupabase(this.client);

  final SupabaseClient client;

  Future<void> cadastrarCredenciais(String email, String senha) async {
    final resultado = await client.auth.signUp(
      email: email.trim().toLowerCase(),
      password: senha,
    );
    if (resultado.session != null) {
      await client.auth.signOut();
      throw StateError(
        'A confirmação de e-mail precisa estar ativada no Supabase.',
      );
    }
    if (resultado.user == null) {
      throw StateError('Não foi possível iniciar o cadastro.');
    }
  }

  Future<void> confirmarCodigoCadastro(String email, String codigo) async {
    final resultado = await client.auth.verifyOTP(
      email: email.trim().toLowerCase(),
      token: codigo.trim(),
      type: OtpType.signup,
    );
    if (resultado.session == null ||
        resultado.user == null ||
        resultado.user!.emailConfirmedAt == null) {
      throw StateError('Não foi possível confirmar o e-mail.');
    }
  }

  Future<void> reenviarCodigoCadastro(String email) async {
    await client.auth.resend(
      email: email.trim().toLowerCase(),
      type: OtpType.signup,
    );
  }

  Future<TipoContaSupabase> entrar(String email, String senha) async {
    final resultado = await client.auth.signInWithPassword(
      email: email.trim().toLowerCase(),
      password: senha,
    );
    if (resultado.session == null || resultado.user == null) {
      throw StateError('Não foi possível iniciar a sessão.');
    }
    if (resultado.user!.emailConfirmedAt == null) {
      await client.auth.signOut();
      throw StateError('Confirme o e-mail antes de entrar.');
    }
    return tipoContaAtual();
  }

  Future<TipoContaSupabase> tipoContaAtual() async {
    final usuario = client.auth.currentUser;
    if (usuario == null || usuario.emailConfirmedAt == null) {
      throw StateError('Entre com uma conta de e-mail confirmado.');
    }
    final veterinaria = await client
        .from('veterinarias')
        .select('id')
        .eq('id', usuario.id)
        .maybeSingle();
    if (veterinaria != null) return TipoContaSupabase.veterinaria;
    final perfil = await client
        .from('usuarios')
        .select('id')
        .eq('id', usuario.id)
        .maybeSingle();
    return perfil == null
        ? TipoContaSupabase.completarCadastro
        : TipoContaSupabase.usuario;
  }

  Future<void> sair() => client.auth.signOut();
}
