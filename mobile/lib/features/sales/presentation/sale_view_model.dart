import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../../core/network/api_client.dart';
import '../data/sale_repository.dart';

class SaleViewModel extends ChangeNotifier {
  SaleViewModel(this.repo);
  final SaleRepository repo;
  bool busy = false, unknown = false, disposed = false;
  ApiFailure? error;
  List<({int id, String label})> cycles = [];
  SaleOptions? options;
  SaleRecord? detail;
  CostState? state;
  List<SaleRecord> rows = [];
  int last = 1, page = 1;
  String? gross;
  SaleDraft? pending;
  String? _key;
  Future<bool> run(Future<void> Function() action) async {
    if (busy) return false;
    busy = true;
    error = null;
    notifyListeners();
    try {
      await action();
      return true;
    } on ApiFailure catch (e) {
      error = e;
      return false;
    } finally {
      busy = false;
      if (!disposed) notifyListeners();
    }
  }

  Future<bool> loadCycles() => run(() async {
    cycles = await repo.cycles();
  });
  Future<bool> load(int cycle, int n) => run(() async {
    options = await repo.options(cycle);
    final r = await repo.list(cycle, n);
    rows = r.rows;
    last = r.last;
    page = n;
  });
  Future<bool> loadDetail(int id) => run(() async {
    detail = await repo.detail(id);
  });
  Future<bool> loadCosts(int cycle, int id) => run(() async {
    state = await repo.costState(cycle, id);
  });
  Future<bool> saveCosts(int cycle, int id, List<CostLine> rows) =>
      run(() async {
        state = await repo.saveCosts(cycle, id, state!.version, rows);
      });
  Future<bool> preview(
    int cycle,
    String qty,
    String unit,
    String price,
    String basis,
  ) => run(() async {
    gross = await repo.preview(cycle, qty, unit, price, basis);
  });
  Future<bool> record(int cycle, SaleDraft draft) async {
    if (busy) return false;
    if (!unknown) {
      pending = draft;
      final random = Random.secure();
      final bytes = List.generate(16, (_) => random.nextInt(256));
      bytes[6] = 64 | (bytes[6] & 15);
      bytes[8] = 128 | (bytes[8] & 63);
      final s = bytes.map((n) => n.toRadixString(16).padLeft(2, '0')).join();
      _key =
          '${s.substring(0, 8)}-${s.substring(8, 12)}-${s.substring(12, 16)}-${s.substring(16, 20)}-${s.substring(20)}';
    }
    return run(() async {
      try {
        detail = await repo.record(cycle, pending!, _key!);
        unknown = false;
      } on ApiFailure catch (e) {
        unknown = e.status == 0 || e.status >= 500;
        rethrow;
      }
    });
  }

  @override
  void dispose() {
    disposed = true;
    super.dispose();
  }
}
