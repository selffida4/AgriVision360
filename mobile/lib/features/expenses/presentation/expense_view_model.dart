import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../../core/network/api_client.dart';
import '../data/expense_repository.dart';
import '../models/expense.dart';

class ExpenseViewModel extends ChangeNotifier {
  ExpenseViewModel(this.repo, this.sessionFailure);
  final ExpenseRepository repo;
  final Future<void> Function(ApiFailure) sessionFailure;
  ExpenseOptions? options;
  ExpensePage? page;
  ExpenseRecord? original;
  ApiFailure? error;
  bool busy = false;
  bool _disposed = false;
  final String key = List.generate(
    16,
    (_) => Random.secure().nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
  String? filter;
  Future<bool> load({
    int? id,
    int number = 1,
    bool overview = false,
    String? phase,
  }) => run(() async {
    options ??= await repo.options();
    if (overview) {
      page = await repo.list(number, phase);
      filter = phase;
    }
    if (id != null) original = await repo.detail(id);
  });
  AllocationState? allocation;
  Future<bool> loadAllocation(int id) => run(() async {
    options = await repo.options();
    allocation = await repo.allocation(id);
  });
  Future<bool> saveAllocation(int id, List<CropShare> rows) => run(() async {
    await repo.saveShares(id, allocation!.version, rows);
  });
  Future<bool> save(ExpenseInput input, {bool shared = false}) => run(() async {
    original = await repo.save(input, key, original, shared: shared);
  });
  Future<bool> confirm(String amount) => run(() async {
    original = await repo.confirm(original!, amount);
  });
  Future<bool> notIncurred(String reason) => run(() async {
    original = await repo.notIncurred(original!, reason);
  });
  Future<bool> run(Future<void> Function() action) async {
    if (busy || _disposed) return false;
    busy = true;
    error = null;
    notifyListeners();
    try {
      await action();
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
