import 'package:flutter/foundation.dart';

import '../../../core/network/api_client.dart';
import '../data/comparison_repository.dart';

class ComparisonViewModel extends ChangeNotifier {
  ComparisonViewModel(this.repo, this.listing);
  final ComparisonRepository repo;
  final int listing;
  Set<int>? selection;
  Comparison? result;
  ApiFailure? error;
  bool loading = false;
  int _request = 0;
  Future<void> load({Set<int>? ids}) async {
    final request = ++_request;
    selection = ids;
    loading = true;
    error = null;
    notifyListeners();
    try {
      final next = await repo.read(listing, ids);
      if (request == _request) result = next;
    } on ApiFailure catch (e) {
      if (request == _request) error = e;
    } finally {
      if (request == _request) {
        loading = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _request++;
    super.dispose();
  }
}
