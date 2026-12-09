import 'dart:math';

import 'package:flutter/services.dart';

import 'package:flutter/foundation.dart';

import '../../../core/network/api_client.dart';
import '../data/market_repository.dart';

String _submissionKey() {
  final random = Random.secure();
  final bytes = List.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 15) | 64;
  bytes[8] = (bytes[8] & 63) | 128;
  final s = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  return '${s.substring(0, 8)}-${s.substring(8, 12)}-${s.substring(12, 16)}-${s.substring(16, 20)}-${s.substring(20)}';
}

class MarketViewModel extends ChangeNotifier {
  MarketViewModel(this.repo);
  final MarketRepository repo;
  MarketListing? detail;
  Future<bool> loadDetail(int id) => _run(() async {
    detail = await repo.listing(id);
  });
  Future<bool> favouriteDetail(MarketListing row) => _run(() async {
    await repo.favourite(row.id, !row.favourite);
    detail = await repo.listing(row.id);
  });
  Future<bool> transition(int id, String action) => _run(() async {
    await repo.transition(id, action);
    page = await repo.listings(true, page?.page ?? 1, search, false, filters);
  });
  List<({int id, String label, String kg})>? batches;
  Future<bool> loadBatches() => _run(() async {
    batches = await repo.batches();
  });
  Future<bool> saveCrop({
    int? id,
    required int harvest,
    required String location,
    required String description,
    required String quantity,
    required String unit,
    required String price,
    required String basis,
    required bool publish,
  }) => _run(
    () => repo.saveCrop(
      id: id,
      harvest: harvest,
      location: location,
      description: description,
      quantity: quantity,
      unit: unit,
      price: price,
      basis: basis,
      publish: publish,
    ),
  );
  Uint8List? pendingPhoto;
  String? photoFailure;
  String? _uploadKey;
  List<int>? editedImages;
  Future<Uint8List> image(int listing, int id) => repo.image(listing, id);
  Future<bool> pickPhoto() => _run(() async {
    photoFailure = null;
    try {
      final bytes = await const MethodChannel('agrivision360/listing_photos')
          .invokeMethod<Uint8List>('pick');
      if (bytes != null) {
        pendingPhoto = bytes;
        _uploadKey = _submissionKey();
      }
    } on PlatformException catch (e) {
      photoFailure = e.code;
    }
  });
  Future<bool> uploadPhoto(MarketListing listing) => _run(() async {
    final bytes = pendingPhoto;
    if (bytes == null) return;
    final id = await repo.upload(listing.id, bytes, _uploadKey!);
    editedImages = {...(editedImages ?? listing.images), id}.toList();
    pendingPhoto = null;
  });
  Future<bool> removePhoto(MarketListing listing, int image) => _run(() async {
    await repo.deleteImage(listing.id, image);
    editedImages = [
      for (final id in editedImages ?? listing.images)
        if (id != image) id,
    ];
  });
  MarketOptions? options;
  MarketPage? page;
  String? category, unit;
  bool busy = false;
  ApiFailure? error;
  bool _disposed = false;
  String? _key;
  (String, int, String, String)? _lastReport;
  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  Future<bool> _run(Future<void> Function() action) async {
    if (busy || _disposed) return false;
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
      if (!_disposed) notifyListeners();
    }
  }

  String? targetLabel;
  Future<bool> loadOptions({String? type, int? id}) => _run(() async {
    if (type != null && id != null) {
      targetLabel = await repo.targetLabel(type, id);
    }
    options = await repo.options();
  });
  String search = '';
  bool savedOnly = false;
  Map<String, String> filters = {};
  Future<bool> loadPage(
    bool mine,
    int number, {
    String? query,
    bool? saved,
    Map<String, String>? selectedFilters,
  }) => _run(() async {
    search = query ?? search;
    savedOnly = saved ?? savedOnly;
    filters = selectedFilters ?? filters;
    page = await repo.listings(mine, number, search, savedOnly, filters);
  });
  Future<bool> toggleFavourite(MarketListing row) => _run(() async {
    await repo.favourite(row.id, !row.favourite);
    page = await repo.listings(
      false,
      page?.page ?? 1,
      search,
      savedOnly,
      filters,
    );
  });
  void chooseCategory(String? value) {
    category = value;
    if (!(options?.units[value]?.contains(unit) ?? false)) unit = null;
    error = null;
    notifyListeners();
  }

  void chooseUnit(String? value) {
    unit = value;
    error = null;
    notifyListeners();
  }

  Future<bool> save(ProviderDraft draft, int? id, bool publish) =>
      _run(() => repo.save(draft, id, publish));
  Future<bool> report(String type, int id, String reason, String explanation) =>
      _run(() async {
        final payload = (type, id, reason, explanation);
        if (_lastReport != payload) {
          _key = _submissionKey();
          _lastReport = payload;
        }
        await repo.report(type, id, reason, explanation, _key!);
      });
}
