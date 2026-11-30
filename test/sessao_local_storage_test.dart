import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_vethome/services/sessao_local_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _StorageFake extends LocalStorage {
  String? session;
  bool falhar = false;

  @override
  Future<void> initialize() async {}
  @override
  Future<bool> hasAccessToken() async => session != null;
  @override
  Future<String?> accessToken() async => session;
  @override
  Future<void> persistSession(String value) async {
    if (falhar) throw StateError('Falha simulada');
    session = value;
  }
  @override
  Future<void> removePersistedSession() async => session = null;
}

void main() {
  test('somente persiste a sessão quando lembrar de mim é escolhido', () async {
    final delegate = _StorageFake()..session = 'antiga';
    final storage = SessaoLocalStorage(delegate);
    await storage.configurar(false);
    await storage.persistSession('temporaria');
    expect(delegate.session, isNull);
    await storage.configurar(true);
    await storage.persistSession('lembrada');
    expect(delegate.session, 'lembrada');
    await storage.removePersistedSession();
    expect(delegate.session, isNull);
  });

  test('falha no armazenamento é propagada e a fila pode ser reutilizada', () async {
    final delegate = _StorageFake()..falhar = true;
    final storage = SessaoLocalStorage(delegate);
    await expectLater(storage.persistSession('sessao'), throwsStateError);
    delegate.falhar = false;
    await storage.persistSession('nova');
    expect(delegate.session, 'nova');
  });
}
