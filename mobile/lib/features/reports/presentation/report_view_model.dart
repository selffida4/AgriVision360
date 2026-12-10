import 'package:flutter/foundation.dart';

import '../../../core/network/api_client.dart';
import '../data/report_repository.dart';

class ReportViewModel extends ChangeNotifier {
  ReportViewModel(this.repo);
  final ReportRepository repo;
  List<ReportChoice> choices = [];
  CropReportData? data;
  Readiness? readiness;
  ApiFailure? error;
  bool loading = false;
  int _generation = 0;
  Future<bool> decide(
    int cycle,
    String action, {
    String? reason,
    int? expense,
    int? expenseVersion,
  }) async {
    if (loading || readiness == null) return false;
    final generation = ++_generation;
    loading = true;
    error = null;
    notifyListeners();
    try {
      late Readiness next;
      if (action == 'resolve') {
        await repo.resolveEstimate(expense!, expenseVersion!, reason!);
        next = await repo.ready(cycle);
      } else {
        next = await repo.transition(
          cycle,
          action,
          readiness!.revision,
          reason: reason,
        );
      }
      if (generation == _generation) {
        readiness = next;
        data = next.report;
      }
      return true;
    } on ApiFailure catch (e) {
      if (generation == _generation) error = e;
      return false;
    } finally {
      if (generation == _generation) {
        loading = false;
        notifyListeners();
      }
    }
  }

  Future<void> load(int id, {String? season, bool checklist = false}) async {
    final version = ++_generation;
    loading = true;
    error = null;
    notifyListeners();
    try {
      final options = choices.isEmpty ? await repo.choices() : choices;
      final ready = checklist ? await repo.ready(id) : null;
      final report = ready?.report ?? await repo.read(id, season);
      if (version == _generation) {
        choices = options;
        readiness = ready;
        data = report;
      }
    } on ApiFailure catch (e) {
      if (version == _generation) error = e;
    } finally {
      if (version == _generation) {
        loading = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _generation++;
    super.dispose();
  }
}
