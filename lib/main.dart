import 'package:flutter/material.dart';
import 'package:flutter_vethome/pages/entrada_conectada.dart';
import 'package:flutter_vethome/services/autenticacao_supabase.dart';
import 'package:flutter_vethome/services/sessao_local_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'pages/login_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const url = String.fromEnvironment('SUPABASE_URL');
  const chave = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
  if (url.isEmpty || chave.isEmpty) {
    runApp(const MeuApp());
    return;
  }
  try {
    final localStorage = SessaoLocalStorage(SharedPreferencesLocalStorage(
      persistSessionKey: 'sb-${Uri.parse(url).host.split('.').first}-auth-token',
    ));
    await Supabase.initialize(
      url: url,
      publishableKey: chave,
      authOptions: FlutterAuthClientOptions(localStorage: localStorage),
    );
    runApp(MeuApp(
      autenticacao: AutenticacaoSupabase(Supabase.instance.client),
      storage: localStorage,
    ));
  } catch (_) {
    runApp(const MeuApp(erroInicializacao: true));
  }
}


class MeuApp extends StatelessWidget{
  const MeuApp({super.key, this.autenticacao, this.storage, this.erroInicializacao = false});

  final AutenticacaoSupabase? autenticacao;
  final SessaoLocalStorage? storage;
  final bool erroInicializacao;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Login',
      theme: ThemeData(
        useMaterial3: true
      ),
      home: autenticacao == null || storage == null
          ? Scaffold(
              body: Center(child: Text(
                erroInicializacao
                    ? 'Não foi possível iniciar a conexão. Verifique a configuração do Supabase.'
                    : 'Configure SUPABASE_URL e SUPABASE_PUBLISHABLE_KEY para usar o aplicativo.',
                textAlign: TextAlign.center,
              )),
            )
          : autenticacao!.client.auth.currentSession == null
              ? LoginPage(
                  autenticacao: autenticacao,
                  configurarPersistencia: storage!.configurar,
                  entradaOnlineBuilder: (_) => EntradaConectada(
                    autenticacao: autenticacao!, storage: storage!,
                  ),
                )
              : EntradaConectada(autenticacao: autenticacao!, storage: storage!),
    );
  }  
}



