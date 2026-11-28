import 'package:flutter_vethome/data/local_storage.dart';

class EditPetTestStorage extends LocalStorage {
  LocalState? snapshot;

  @override
  Future<LocalLoadResult> load() async {
    final state = snapshot;
    return state == null
        ? const LocalLoadResult.empty()
        : LocalLoadResult.valid(state);
  }

  @override
  Future<void> save(LocalState state) async {
    snapshot = LocalState.fromJson(state.toJson());
  }
}
