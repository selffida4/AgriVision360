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
