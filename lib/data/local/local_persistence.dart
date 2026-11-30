import 'package:flutter/foundation.dart'
    show ValueListenable, ValueNotifier, debugPrint;

import 'local_state_mapper.dart';
import 'local_storage.dart';
import 'persistence_exceptions.dart';

/// Mecânica de persistência local: fila de gravações, carga inicial, recarga
/// após conflito, exclusão dos dados e rollback de mutações inválidas.
///
/// Não conhece as regras de negócio: o que vai e volta do disco passa por
/// [LocalStateMapper]. O [VetRepository] chama [ensureWritable] antes de
/// alterar algo e [save] depois.
class LocalPersistence {
  LocalPersistence._();

  static LocalStorage? _storage;
  static LocalStorage? _lastLocal;
  // Último estado persistível validado; base para reverter mutações inválidas.
  static LocalState? _lastValid;
  static Future<bool> _pendingSave = Future.value(true);
  static Future<bool>? _pendingRetry;
  static int _saveSequence = 0;
  static int _repositoryVersion = 0;
  static int _reloadRequestSequence = 0;
  static int _initializeRequestSequence = 0;
  static bool _clearInProgress = false;
  static final _unsavedChanges = ValueNotifier(false);
  static final _savingChanges = ValueNotifier(false);
  static Object? lastPersistenceError;
  static LocalLoadStatus _persistenceStatus = LocalLoadStatus.empty;

  static LocalLoadStatus get persistenceStatus => _persistenceStatus;
  static ValueListenable<bool> get unsavedChanges => _unsavedChanges;
  static ValueListenable<bool> get savingChanges => _savingChanges;

  static bool get persistenceBlocked =>
      _persistenceStatus == LocalLoadStatus.invalid ||
      _persistenceStatus == LocalLoadStatus.unavailable;

  /// Deve terminar antes de runApp. Também permite simular reinício nos testes.
  static Future<void> initialize({LocalStorage? storage}) async {
    final requestSequence = ++_initializeRequestSequence;
    final repositoryVersion = _repositoryVersion;
    if (_clearInProgress) return;

    await flush();
    if (requestSequence != _initializeRequestSequence ||
        repositoryVersion != _repositoryVersion ||
        _clearInProgress ||
        _savingChanges.value ||
        _unsavedChanges.value) {
      return;
    }

    final local = storage ?? LocalStorage();
    final result = await local.load();
    if (requestSequence != _initializeRequestSequence ||
        repositoryVersion != _repositoryVersion ||
        _clearInProgress ||
        _savingChanges.value ||
        _unsavedChanges.value) {
      return;
    }

    _applyLoadResult(local, result);
  }

  /// Substitui o estado desta sessão pela revisão salva por outra janela.
  /// Em caso de falha, conserva a sessão atual e suas alterações pendentes.
  static Future<bool> reloadLatestAfterConflict() async {
    if (lastPersistenceError is! LocalStorageConflictException ||
        _savingChanges.value ||
        _clearInProgress) {
      return false;
    }

    final previousLocal = _lastLocal;
    if (previousLocal == null) return false;
    final repositoryVersion = _repositoryVersion;
    final requestSequence = ++_reloadRequestSequence;
    final local = previousLocal.createReloadInstance();
    final result = await local.load();
    if (result.status == LocalLoadStatus.invalid ||
        result.status == LocalLoadStatus.unavailable) {
      return false;
    }
    // A sessão pode mudar enquanto a leitura aguarda o armazenamento. Não deixe
    // um snapshot antigo sobrescrever mutações, exclusões ou outra recarga.
    if (requestSequence != _reloadRequestSequence ||
        repositoryVersion != _repositoryVersion ||
        _savingChanges.value ||
        _clearInProgress ||
        !identical(_lastLocal, previousLocal) ||
        lastPersistenceError is! LocalStorageConflictException) {
      return false;
    }
    _applyLoadResult(local, result);
    return true;
  }

  static void _applyLoadResult(LocalStorage local, LocalLoadResult result) {
    _repositoryVersion++;
    _storage = null;
    _lastLocal = local;
    _lastValid = null;
    final state = result.state;
    LocalStateMapper.applyLoaded(state);
    _persistenceStatus = result.status;
    lastPersistenceError = persistenceBlocked ? result.error : null;
    _pendingSave = Future.value(!persistenceBlocked);
    _storage = persistenceBlocked ? null : local;
    _lastValid = _storage == null ? null : LocalStateMapper.capture();
    _unsavedChanges.value = false;
    _savingChanges.value = false;
  }

  /// Nova leitura pelo fluxo de [initialize], só quando o armazenamento estava
  /// indisponível. Não grava nada; snapshot inválido continua bloqueado.
  static Future<void> retryInitialization() async {
    if (_persistenceStatus != LocalLoadStatus.unavailable) return;
    await initialize(storage: _lastLocal);
  }

  /// Aguarda a fila; false indica falha, sem lançar erro assíncrono nas telas.
  static Future<bool> flush() => _pendingSave;

  /// Remove o snapshot local e retorna à demonstração padrão em memória.
  /// Dados demonstrativos não são gravados novamente até a próxima alteração.
  static Future<bool> clearLocalData() async {
    final storage = _lastLocal;
    if (storage == null || _clearInProgress) return false;
    _clearInProgress = true;
    // Invalida qualquer recarga assíncrona iniciada antes da exclusão.
    _repositoryVersion++;
    try {
      // Bloqueia novas mutações antes de esperar a fila, para que nenhuma
      // gravação posterior possa recriar o snapshot depois do tombstone.
      await flush();
      try {
        await storage.clear();
      } catch (error) {
        lastPersistenceError = error;
        return false;
      }

      LocalStateMapper.reset();

      _storage = storage;
      _lastValid = null;
      _pendingSave = Future.value(true);
      _pendingRetry = null;
      _persistenceStatus = LocalLoadStatus.empty;
      lastPersistenceError = null;
      _unsavedChanges.value = false;
      _savingChanges.value = false;
      return true;
    } finally {
      _clearInProgress = false;
    }
  }

  /// Tenta gravar o último estado válido sem reaplicar a ação que o gerou.
  static Future<bool> retrySave() {
    final retry = _pendingRetry;
    if (retry != null) return retry;
    if (_clearInProgress) return Future<bool>.value(false);
    final storage = _storage;
    final state = _lastValid;
    if (storage == null || state == null || !_unsavedChanges.value) {
      return flush();
    }
    _queueSave(storage, state, onlyAfterFailure: true);
    return _pendingRetry = flush().whenComplete(() => _pendingRetry = null);
  }

  static void ensureWritable() {
    if (_clearInProgress) {
      throw const PersistenceClearingException();
    }
    if (persistenceBlocked) {
      throw const PersistenceBlockedException();
    }
  }

  static void save() {
    ensureWritable();
    final storage = _storage;
    // Testes/telas isolados continuam podendo usar o repositório em memória.
    if (storage == null) return;
    final state = LocalStateMapper.capture();
    try {
      state.toValidatedJson();
    } catch (error) {
      // Mutação inválida: devolve a memória ao último estado validado.
      final rollback = _lastValid;
      if (rollback != null) LocalStateMapper.restore(rollback);
      lastPersistenceError = error;
      debugPrint('VetHome: mutação revertida por snapshot inválido.');
      rethrow;
    }
    _lastValid = state;
    _queueSave(storage, state);
  }

  static void _queueSave(
    LocalStorage storage,
    LocalState state, {
    bool onlyAfterFailure = false,
  }) {
    // Captura cada estado e serializa as gravações para evitar inversão de ordem.
    final sequence = ++_saveSequence;
    _repositoryVersion++;
    _unsavedChanges.value = true;
    _savingChanges.value = true;
    _pendingSave = _pendingSave.then((previousSaved) async {
      if (onlyAfterFailure && previousSaved) {
        if (sequence == _saveSequence) {
          _savingChanges.value = false;
          _unsavedChanges.value = false;
        }
        return true;
      }
      try {
        await storage.save(state);
        lastPersistenceError = null;
        if (sequence == _saveSequence) {
          _savingChanges.value = false;
          _unsavedChanges.value = false;
        }
        return true;
      } catch (error) {
        lastPersistenceError = error;
        if (sequence == _saveSequence) {
          _savingChanges.value = false;
          _unsavedChanges.value = true;
        }
        debugPrint('VetHome: falha ao salvar estado local.');
        return false;
      }
    });
  }
}
