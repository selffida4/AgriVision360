import 'package:flutter/foundation.dart';

import '../../../core/network/api_client.dart';
import '../data/farms_repository.dart';
import '../models/farm_record.dart';

class FarmsViewModel extends ChangeNotifier {
  FarmsViewModel(this._repository, this._onAuthFailure);
  final FarmsRepository _repository;
  final Future<void> Function(ApiFailure) _onAuthFailure;
  List<FarmRecord> records = [];
  int page = 1, lastPage = 1;
  FarmRecord? farm;
  FieldRecord? field;
  bool busy = false;
  ApiFailure? error;
  bool _disposed = false;

  Future<bool> list([int number = 1]) => _run(() async {
    final result = await _repository.list(number);
    records = result.items;
    page = result.page;
    lastPage = result.lastPage;
  });

  Future<bool> load(int farmId, int? fieldId) => _run(() async {
    if (fieldId == null) {
      farm = await _repository.farm(farmId);
    } else {
      field = await _repository.field(farmId, fieldId);
    }
  });

  Future<bool> saveFarm(int? id, FarmDraft draft) =>
      _run(() => _repository.saveFarm(id, draft));
  Future<bool> saveField(int farmId, int? id, FieldDraft draft) =>
      _run(() => _repository.saveField(farmId, id, draft));
  Future<bool> manage(
    int farmId,
    int? fieldId, {
    required bool archive,
    int? fieldCount,
  }) => _run(
    () => _repository.manage(
      farmId,
      fieldId,
      archive: archive,
      fieldCount: fieldCount,
    ),
  );

  Future<bool> _run(Future<void> Function() operation) async {
    if (busy || _disposed) return false;
    busy = true;
    error = null;
    notifyListeners();
    try {
      await operation();
      return true;
    } on ApiFailure catch (failure) {
      error = failure;
      await _onAuthFailure(failure);
      return false;
    } finally {
      busy = false;
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
