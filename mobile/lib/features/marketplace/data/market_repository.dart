import '../../../core/network/api_client.dart';

import 'dart:typed_data';

typedef _Json = Map<String, Object?>;
typedef MarketOptions = ({
  Map<String, List<String>> units,
  List<String> reasons,
});
typedef MarketPage = ({List<MarketListing> rows, int page, int last});
typedef ProviderDraft = ({
  String title,
  String category,
  String unit,
  String amount,
  String location,
  String availability,
  String description,
});

class MarketListing {
  MarketListing.fromJson(Map<String, Object?> row)
    : id = row['id'] as int,
      owner = row['user_id'] as int,
      title = row['title'] as String,
      category = row['category'] as String,
      status = row['status'] as String,
      harvest = row['harvest_id'] as int?,
      remaining = row['remaining_kg'] as String?,
      advertised = row['advertised_quantity'] as String?,
      quantityUnit = row['quantity_unit'] as String?,
      stale = row['stale_price'] == true,
      priceUpdated = DateTime.tryParse(row['price_updated_at'] as String? ?? '')
          ?.toLocal(),
      expires = DateTime.tryParse(row['expires_at'] as String? ?? '')
          ?.toLocal(),
      favourite = row['favourite'] == true,
      images = List<int>.from(row['image_ids'] as List? ?? const []),
      unit = row['billing_unit'] as String?,
      amount = row['price_pkr'] as String?,
      location = row['location'] as String,
      availability = row['availability'] as String? ?? '',
      description = row['description'] as String? ?? '';
  final int id, owner;
  final bool favourite;
  final int? harvest;
  final String? remaining, advertised, quantityUnit;
  final bool stale;
  final DateTime? priceUpdated, expires;
  final List<int> images;
  final String title, category, status, location, availability, description;
  final String? unit, amount;
}

class MarketRepository {
  MarketRepository(this.api);
  final ApiClient api;
  Future<MarketListing> listing(int id) async => MarketListing.fromJson(
    await api.send('GET', '/marketplace/listings/$id', authenticated: true)
        as _Json,
  );
  Future<void> transition(int id, String action) async {
    await api.send(
      'POST',
      '/marketplace/listings/$id/$action',
      authenticated: true,
    );
  }

  Future<List<({int id, String label, String kg})>> batches() async {
    final items = <({int id, String label, String kg})>[];
    int page = 1, last;
    do {
      final data = await api.send(
        'GET',
        '/marketplace/harvest-batches',
        authenticated: true,
        includeEnvelope: true,
        query: {'page': '$page'},
      ) as _Json;
      for (final row in (data['data'] as List).cast<_Json>()) {
        items.add((
          id: row['id'] as int,
          label:
              '${row['farm']} · ${row['field']} · ${row['crop'] ?? ''} · ${row['harvest_date']} (#${row['id']})',
          kg: (row['balance'] as _Json)['remaining_kg'] as String,
        ));
      }
      last = data['last_page'] as int;
      page++;
    } while (page <= last);
    return items;
  }

  Future<void> saveCrop({
    int? id,
    required int harvest,
    required String location,
    required String description,
    required String quantity,
    required String unit,
    required String price,
    required String basis,
    required bool publish,
  }) async {
    await api.send(
      id == null ? 'POST' : 'PUT',
      '/marketplace/crop-listings${id == null ? '' : '/$id'}',
      authenticated: true,
      body: {
        'harvest_id': harvest,
        'location': location,
        'description': description,
        'advertised_quantity': quantity,
        'quantity_unit': unit,
        'price_pkr': price.isEmpty ? null : price,
        'billing_unit': price.isEmpty ? null : basis,
        'publish': publish,
      },
    );
  }

  Future<Uint8List> image(int listing, int image) =>
      api.readPhoto('/marketplace/listings/$listing/images/$image');
  Future<int> upload(int listing, Uint8List bytes, String key) =>
      api.uploadPhoto('/marketplace/listings/$listing/images', bytes, key);
  Future<void> deleteImage(int listing, int image) async {
    await api.send(
      'DELETE',
      '/marketplace/listings/$listing/images/$image',
      authenticated: true,
    );
  }

  Future<String> targetLabel(String type, int id) async {
    final row = await api.send(
      'GET',
      '/marketplace/report-targets/$type/$id',
      authenticated: true,
    ) as _Json;
    return row['label'] as String;
  }

  Future<MarketOptions> options() async {
    final json = await api.send(
      'GET',
      '/marketplace/options',
      authenticated: true,
    ) as _Json;
    final units = (json['billing_units'] as Map).cast<String, List>();
    return (
      units: units.map((key, v) => MapEntry(key, List<String>.from(v))),
      reasons: List<String>.from(json['report_reasons'] as List),
    );
  }

  Future<MarketPage> listings(
    bool mine,
    int page,
    String search,
    bool saved,
    Map<String, String> filters,
  ) async {
    final json = await api.send(
      'GET',
      '/marketplace/listings',
      authenticated: true,
      includeEnvelope: true,
      query: {
        ...filters,
        'mine': mine ? '1' : '0',
        'page': '$page',
        if (search.isNotEmpty) 'q': search,
        if (saved) 'saved': '1',
      },
    ) as _Json;
    return (
      rows: (json['data'] as List)
          .cast<_Json>()
          .map(MarketListing.fromJson)
          .toList(),
      page: json['current_page'] as int,
      last: json['last_page'] as int,
    );
  }

  Future<void> favourite(int id, bool saved) async {
    await api.send(
      'PUT',
      '/marketplace/listings/$id/favourite',
      authenticated: true,
      body: {'saved': saved},
    );
  }

  Future<void> save(ProviderDraft d, int? id, bool publish) async {
    await api.send(
      id == null ? 'POST' : 'PUT',
      '/marketplace/provider-listings${id == null ? '' : '/$id'}',
      authenticated: true,
      body: {
        'category': d.category,
        'billing_unit': d.unit,
        'title': d.title,
        'price_pkr': d.amount,
        'availability': d.availability,
        'location': d.location,
        'description': d.description,
        'publish': publish,
      },
    );
  }

  Future<void> report(
    String type,
    int id,
    String reason,
    String explanation,
    String key,
  ) async {
    await api.send(
      'POST',
      '/marketplace/reports',
      authenticated: true,
      body: {
        'target_type': type,
        'target_id': id,
        'reason': reason,
        'explanation': explanation,
        'submission_key': key,
      },
    );
  }
}
