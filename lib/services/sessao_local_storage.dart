import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SessaoLocalStorage extends LocalStorage {
  SessaoLocalStorage(this._storage);

  final LocalStorage _storage;
  bool _lembrar = true;
  Future<void> _fila = Future.value();

  Future<void> _enfileirar(Future<void> Function() operacao) {
    final resultado = _fila.then((_) => operacao());
    _fila = resultado.then<void>((_) {}, onError: (Object _, StackTrace _) {
      debugPrint('Não foi possível atualizar o armazenamento da sessão.');
    });
    return resultado;
  }

  Future<void> configurar(bool lembrar) => _enfileirar(() async {
    _lembrar = lembrar;
    if (!lembrar) await _storage.removePersistedSession();
  });

  @override
  Future<void> initialize() => _storage.initialize();
  @override
  Future<bool> hasAccessToken() => _storage.hasAccessToken();
  @override
  Future<String?> accessToken() => _storage.accessToken();
  @override
  Future<void> removePersistedSession() =>
      _enfileirar(_storage.removePersistedSession);
  @override
  Future<void> persistSession(String session) => _enfileirar(() async {
    if (_lembrar) await _storage.persistSession(session);
  });
}
