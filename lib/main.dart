import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'auth/auth_session.dart';
import 'auth/authentication.dart';
import 'data/local_data_manager.dart';
import 'data/vet_repository.dart';
import 'data/gabriela_profile_repository.dart';
import 'pages/critical_storage_error_page.dart';
import 'routes/app_routes.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await VetRepository.initialize();
  await GabrielaProfileRepository.initialize();
  runApp(
    const VetHomeApp(
      authentication: DemoAuthentication.enabled ? DemoAuthentication() : null,
    ),
  );
}

class VetHomeApp extends StatefulWidget {
  const VetHomeApp({super.key, this.authentication});

  final Authentication? authentication;

  @override
  State<VetHomeApp> createState() => _VetHomeAppState();
}

class _VetHomeAppState extends State<VetHomeApp> {
  late final _session = AuthSession(widget.authentication);
  late final _routes = AppRoutes(_session);

  // Nova leitura (sem gravação); reconstrói o app para refletir o novo status.
  Future<void> _retryStorage() async {
    await VetRepository.retryInitialization();
    if (mounted) setState(() {});
  }

  Future<bool> _clearLocalData() async {
    final cleared = await LocalDataManager.clearUserData();
    if (cleared && mounted) {
      _session.end();
      setState(() {});
    }
    return cleared;
  }

  @override
  Widget build(BuildContext context) {
    final blocked = VetRepository.persistenceBlocked;
    return AuthScope(
      session: _session,
      child: MaterialApp(
        key: ValueKey(blocked ? 'vethome-blocked-app' : 'vethome-app'),
        debugShowCheckedModeBanner: false,
        title: 'VetHome',
        locale: const Locale('pt', 'BR'),
        supportedLocales: const [Locale('pt', 'BR')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: VetTheme.light(),
        themeMode: ThemeMode.light,
        home: blocked
            ? CriticalStorageErrorPage(
                status: VetRepository.persistenceStatus,
                onRetry: _retryStorage,
                onClear: _clearLocalData,
              )
            : null,
        onGenerateRoute: blocked ? null : _routes.generate,
        onGenerateInitialRoutes: blocked ? null : _routes.initialRoutes,
      ),
    );
  }
}
