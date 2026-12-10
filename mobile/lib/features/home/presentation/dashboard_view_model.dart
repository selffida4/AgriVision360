import 'package:flutter/foundation.dart';

import '../../../core/network/api_client.dart';
import '../data/dashboard_repository.dart';

class DashboardViewModel extends ChangeNotifier {
  DashboardViewModel(this.repo);
  final DashboardRepository repo;
  Future<List<({String label, String path})>> targets(String action) =>
      repo.targets(action);
  final data = <String, List<SummaryLine>>{},
      errors = <String, ApiFailure>{},
      _versions = <String, int>{};
  bool _disposed = false;
  Future<void> load(String section) async {
    final v = (_versions[section] ?? 0) + 1;
    _versions[section] = v;
    errors.remove(section);
    notifyListeners();
    try {
      final r = await repo.read(section);
      if (!_disposed && _versions[section] == v) data[section] = r;
    } on ApiFailure catch (e) {
      if (!_disposed && _versions[section] == v) errors[section] = e;
    } finally {
      if (!_disposed && _versions[section] == v) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
