import 'package:flutter/foundation.dart';

import '../../../core/device/activity_reminders.dart';
import '../models/crop_activity.dart';
import 'activities_repository.dart';

class ReminderCoordinator extends ChangeNotifier {
  ReminderCoordinator(this.repo, this.device);
  final ActivitiesRepository repo;
  final ActivityReminders device;
  String _owner = '', _language = 'en';
  int _generation = 0;
  String access = 'ready';
  void _state(String value) {
    if (access != value) {
      access = value;
      notifyListeners();
    }
  }

  Future<void> session(String owner, String language) async {
    final changed = _owner != owner;
    _owner = owner;
    _language = language;
    final generation = ++_generation;
    try {
      await device.account(owner);
      if (generation != _generation) return;
      if (owner.isNotEmpty) {
        await refresh();
      } else if (changed) {
        _state('ready');
      }
    } catch (_) {
      if (generation == _generation) _state('unavailable');
    }
  }

  Map<String, Object> _row(CropActivity r) => {
    'id': r.id,
    'date': r.date,
    'active': r.active && !r.readOnly,
    'version': r.version,
    'language': _language,
  };
  Future<void> refresh() async {
    if (_owner.isEmpty) return;
    final run = ++_generation;
    try {
      final rows = await repo.reminders();
      if (run != _generation) return;
      final status = await device.sync(
        _owner,
        rows.map(_row).toList(),
        full: true,
      );
      if (run == _generation) _state(status);
    } catch (_) {
      if (run == _generation) _state('unavailable');
    }
  }

  Future<void> confirmed(CropActivity r) async {
    final run = ++_generation;
    if (_owner.isEmpty) return;
    try {
      final status = await device.sync(_owner, [_row(r)], full: false);
      if (run == _generation) _state(status);
    } catch (_) {
      if (run == _generation) _state('unavailable');
    }
  }

  Future<void> permissions() async {
    try {
      await device.settings();
    } catch (_) {
      _state('unavailable');
    }
  }

  Future<int?> opened() async {
    try {
      final tap = await device.tap();
      return tap != null && tap.owner == _owner && tap.id > 0 ? tap.id : null;
    } catch (_) {
      return null;
    }
  }
}
