import 'package:flutter/foundation.dart';

import '../../../core/network/api_client.dart';
import '../data/activities_repository.dart';
import '../data/reminder_coordinator.dart';
import '../models/crop_activity.dart';

class ActivitiesViewModel extends ChangeNotifier {
  ActivitiesViewModel(this._repo, this.reminders, this._session);
  final ActivitiesRepository _repo;
  final ReminderCoordinator reminders;
  final Future<void> Function(ApiFailure) _session;
  bool busy = false, _disposed = false;
  ApiFailure? error;
  CropActivity? record;
  ActivityPage? page;
  String? date, status;
  Future<bool> list({int? cycle, int number = 1}) => _run(() async {
    page = await _repo.list(
      cycle: cycle,
      date: date,
      status: status,
      page: number,
    );
    await reminders.refresh();
  });
  Future<bool> get(int id) => _run(() async {
    record = await _repo.get(id);
  });
  Future<bool> save(ActivityDraft draft, {int? farm, int? field, int? cycle}) =>
      _run(() async {
        record = await _repo.save(
          draft,
          farm: farm,
          field: field,
          cycle: cycle,
          old: record,
        );
        await reminders.confirmed(record!);
      });
  Future<bool> change(String action, String? newDate) => _run(() async {
    record = await _repo.change(record!, action, newDate);
    await reminders.confirmed(record!);
  });
  Future<bool> _run(Future<void> Function() op) async {
    if (busy || _disposed) return false;
    busy = true;
    error = null;
    notifyListeners();
    try {
      await op();
      return true;
    } on ApiFailure catch (e) {
      error = e;
      await _session(e);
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
