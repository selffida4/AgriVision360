import 'dart:async';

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
  int _generation = 0;
  ActivityPage? _completePage;
  int? _scope;
  DateTime? _fetched;
  (int?, String?, String?, int)? _confirmedQuery;
  bool refreshingConfirmedPage = false;
  Set<String> get markedDays =>
      (_completePage ?? page)?.items.map((a) => a.date).toSet() ?? {};
  Future<bool> list({
    int? cycle,
    int number = 1,
    bool syncReminders = true,
  }) async {
    final generation = ++_generation;
    final query = (cycle, date, status, number);
    refreshingConfirmedPage = query == _confirmedQuery && page != null;
    final now = DateTime.now();
    final age = _fetched == null ? null : now.difference(_fetched!);
    if (!syncReminders &&
        _completePage != null &&
        _scope == cycle &&
        age != null &&
        !age.isNegative &&
        _fetched!.day == now.day &&
        _fetched!.timeZoneOffset == now.timeZoneOffset &&
        age.inSeconds < 30 &&
        number == 1) {
      final items = _completePage!.items
          .where(
            (a) =>
                (date == null || a.date == date) &&
                (status == null ||
                    (status == 'overdue' ? a.overdue : a.status == status)),
          )
          .toList();
      page = (items: items, page: 1, last: 1);
      _confirmedQuery = query;
      error = null;
      busy = false;
      notifyListeners();
      return true;
    }
    if (syncReminders ||
        _scope != cycle ||
        age == null ||
        age.inSeconds >= 30) {
      _completePage = null;
    }
    busy = true;
    error = null;
    notifyListeners();
    try {
      final result = await _repo.list(
        cycle: cycle,
        date: date,
        status: status,
        page: number,
      );
      if (_disposed || generation != _generation) return false;
      page = result;
      _confirmedQuery = query;
      if (date == null &&
          status == null &&
          result.page == 1 &&
          result.last == 1) {
        _completePage = result;
        _scope = cycle;
        _fetched = DateTime.now();
      }
      if (syncReminders) unawaited(reminders.refresh());
      return true;
    } on ApiFailure catch (failure) {
      if (_disposed || generation != _generation) return false;
      error = failure;
      await _session(failure);
      return false;
    } finally {
      if (!_disposed && generation == _generation) {
        busy = false;
        notifyListeners();
      }
    }
  }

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
