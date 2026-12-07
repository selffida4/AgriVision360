import 'package:flutter/foundation.dart';

import '../../../core/network/api_client.dart';
import '../data/cycles_repository.dart';
import '../models/crop_cycle.dart';

class CyclesViewModel extends ChangeNotifier {
  CyclesViewModel(this._repo, this._handleSession);
  final CyclesRepository _repo;
  final Future<void> Function(ApiFailure) _handleSession;
  CropCycle? record;
  CyclePage? page;
  bool busy = false;
  bool _disposed = false;
  ApiFailure? error;

  Future<bool> load({int? id, int number = 1, bool options = false}) =>
      _run(() async {
        if (id == null || options) page = await _repo.list(number);
        if (id != null) record = await _repo.get(id);
      });
  Future<bool> save(int? id, CropPlan draft) => _run(() async {
    record = await _repo.save(id, draft);
  });
  Future<bool> transition(int id, String action) => _run(() async {
    record = await _repo.change(id, action);
  });

  Future<bool> _run(Future<void> Function() work) async {
    if (busy || _disposed) return false;
    busy = true;
    error = null;
    notifyListeners();
    try {
      await work();
      return true;
    } on ApiFailure catch (failure) {
      error = failure;
      await _handleSession(failure);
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
