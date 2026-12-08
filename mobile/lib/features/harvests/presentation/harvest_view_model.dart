import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../../core/network/api_client.dart';
import '../data/harvest_repository.dart';
import '../models/harvest.dart';

class HarvestViewModel extends ChangeNotifier {
  HarvestViewModel(this.repo, this.sessionFailure);
  final HarvestRepository repo;
  final Future<void> Function(ApiFailure) sessionFailure;
  static String _newKey() => List.generate(
    16,
    (_) => Random.secure().nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
  String submissionKey = _newKey();
  LossPage? lossPage;
  Future<bool> loadLosses(int batch, {int number = 1}) => _run(() async {
    lossPage = await repo.losses(batch, number);
  });
  Future<bool> writeLoss(
    int batch,
    LossInput input,
    RecordedLoss? row, {
    bool reverse = false,
  }) => _run(() async {
    await repo.writeLoss(batch, input, submissionKey, row, reverse: reverse);
    submissionKey = _newKey();
  });
  HarvestOverview? overview;
  HarvestDetail? detail;
  ApiFailure? error;
  bool busy = false;
  bool _disposed = false;
  Future<bool> load({int? id, int page = 1}) => _run(() async {
    if (id == null) {
      overview = await repo.list(page);
    } else {
      detail = await repo.detail(id);
    }
  });
  Future<bool> save(HarvestInput input, int? id) => _run(() async {
    await repo.save(
      input,
      id: id,
      version: detail?.batch.version,
      submissionKey: submissionKey,
    );
  });
  Future<bool> _run(Future<void> Function() work) async {
    if (busy || _disposed) return false;
    busy = true;
    error = null;
    notifyListeners();
    try {
      await work();
      return true;
    } on ApiFailure catch (e) {
      error = e;
      await sessionFailure(e);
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
