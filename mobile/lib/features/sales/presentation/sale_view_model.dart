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
  String? previewSold, previewAllocated;
  SaleDraft? pending;
  String? _key;
  List<int> allocationRowIds = [];
  String? allocationErrorKey(int saleId) {
    final index = allocationRowIds.indexOf(saleId);
    return index < 0 ? null : 'rows.$index.amount_pkr';
  }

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
  Future<bool> load(int cycle, int n, {int? correcting}) => run(() async {
    options = await repo.options(cycle, correcting: correcting);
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
        allocationRowIds = [for (final row in rows) row.id];
        state = await repo.saveCosts(cycle, id, state!.version, rows);
      });
  Future<bool> preview(
    int cycle,
    String qty,
    String unit,
    String price,
    String basis,
    List<BatchLine> lines,
  ) => run(() async {
    final r = await repo.preview(cycle, qty, unit, price, basis, lines);
    gross = r.gross;
    previewSold = r.sold;
    previewAllocated = r.allocated;
  });
  String missing = '';
  List<int> identified = [];
  Future<bool> confirmCosts() => run(() async {
    detail = await repo.confirmCosts(detail!);
  });
  Future<bool> correct(
    SaleRecord sale,
    SaleDraft draft,
    String reason,
    String missing,
    List<int> identified,
  ) => run(() async {
    detail = await repo.record(
      sale.cycle!,
      draft,
      '',
      correcting: sale,
      reason: reason,
      missing: missing,
      identified: identified,
    );
  });
  Future<bool> record(
    int cycle,
    SaleDraft draft, {
    String missingNote = '',
    List<int> identifiedIds = const [],
  }) async {
    if (busy) return false;
    if (!unknown) {
      missing = missingNote;
      identified = List.unmodifiable(identifiedIds);
      pending = (
        buyer: draft.buyer,
        date: draft.date,
        quantity: draft.quantity,
        unit: draft.unit,
        price: draft.price,
        basis: draft.basis,
        offer: draft.offer,
        listing: draft.listing,
        complete: draft.complete,
        batches: List<BatchLine>.unmodifiable(draft.batches),
        costs: List<CostLine>.unmodifiable(draft.costs),
      );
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
        detail = await repo.record(
          cycle,
          pending!,
          _key!,
          missing: missing,
          identified: identified,
        );
        unknown = false;
      } on ApiFailure catch (e) {
        unknown =
            e.status == 0 ||
            e.status == 408 ||
            e.status >= 500 ||
            (e.status >= 200 && e.status < 300);
        rethrow;
      } on FormatException {
        unknown = true;
        throw const ApiFailure(0, code: 'unconfirmed_receipt');
      } on TypeError {
        unknown = true;
        throw const ApiFailure(0, code: 'unconfirmed_receipt');
      } on RangeError {
        unknown = true;
        throw const ApiFailure(0, code: 'unconfirmed_receipt');
      }
    });
  }

  @override
  void dispose() {
    disposed = true;
    super.dispose();
  }
}
