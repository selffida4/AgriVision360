import '../../../core/network/api_client.dart';

import 'dart:typed_data';

typedef _Json = Map<String, Object?>;

class ListingCategory {
  ListingCategory.fromJson(Map<String, Object?> row)
    : id = row['id'] as int,
      family = row['family'] as String,
      legacy = row['legacy_key'] as String?,
      english = row['name_en'] as String,
      urdu = row['name_ur'] as String;
  final int id;
  final String family, english, urdu;
  final String? legacy;
  String label(String language) => language == 'ur' ? urdu : english;
  bool supports(String type) => legacy != null
      ? legacy == type
      : family ==
            (type == 'labour' || type == 'agricultural_services'
                ? 'services'
                : type);
}

typedef MarketOptions = ({
  List<ListingCategory> categories,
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
      categoryId = row['listing_category_id'] as int?,
      canEnquire = row['can_enquire'] == true,
      canPropose = row['can_propose'] == true,
      contact = row['contact_phone'] as String?,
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
  final int? categoryId;
  final bool canEnquire;
  final bool canPropose;
  final String? contact;
  final bool favourite;
  final int? harvest;
  final String? remaining, advertised, quantityUnit;
  final bool stale;
  final DateTime? priceUpdated, expires;
  final List<int> images;
  final String title, category, status, location, availability, description;
  final String? unit, amount;
}

class MarketEnquiry {
  MarketEnquiry.fromJson(Map<String, Object?> r)
    : id = r['id'] as int,
      listing = r['listing_id'] as int,
      owner = r['owner_id'] as int,
      closedBy = r['closed_by'] as int?,
      closedAt = DateTime.tryParse(r['closed_at'] as String? ?? ''),
      title = r['title'] as String,
      status = r['status'] as String,
      message = r['message'] as String?,
      response = r['response'] as String?,
      quantity = r['quantity'] as String?,
      unit = r['unit'] as String?,
      price = r['price_pkr'] as String?,
      basis = r['price_basis'] as String?,
      at = DateTime.tryParse(r['created_at'] as String? ?? '');
  final int id, listing, owner;
  final int? closedBy;
  final DateTime? closedAt;
  final String title, status;
  final String? message, response, quantity, unit, price, basis;
  final DateTime? at;
}

class MarketRepository {
  MarketRepository(this.api);
  final ApiClient api;
  Future<MarketEnquiry> closeEnquiry(int id) async => MarketEnquiry.fromJson(
    await api.send(
      'POST',
      '/marketplace/enquiries/$id/close',
      authenticated: true,
      body: {'confirmed': true},
    ) as _Json,
  );
  Future<({List<MarketEnquiry> rows, int page, int last})> enquiries(
    String direction,
    int page,
  ) async {
    final data = await api.send(
      'GET',
      '/marketplace/enquiries',
      authenticated: true,
      includeEnvelope: true,
      query: {'direction': direction, 'page': '$page'},
    ) as _Json;
    return (
      rows: (data['data'] as List)
          .cast<_Json>()
          .map(MarketEnquiry.fromJson)
          .toList(),
      page: data['current_page'] as int,
      last: data['last_page'] as int,
    );
  }

  Future<MarketEnquiry> enquiry(int id) async => MarketEnquiry.fromJson(
    await api.send('GET', '/marketplace/enquiries/$id', authenticated: true)
        as _Json,
  );
  Future<void> enquire(
    int id,
    String message,
    String quantity,
    String unit,
    String price,
    String basis,
    String key,
  ) async {
    await api.send(
      'POST',
      '/marketplace/listings/$id/enquiries',
      authenticated: true,
      body: {
        'submission_key': key,
        'message': message,
        if (quantity.isNotEmpty) ...{'quantity': quantity, 'unit': unit},
        if (price.isNotEmpty) ...{'price_pkr': price, 'price_basis': basis},
      },
    );
  }

  Future<void> respond(int id, String response) async {
    await api.send(
      'POST',
      '/marketplace/enquiries/$id/respond',
      authenticated: true,
      body: {'response': response},
    );
  }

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
    int? categoryId,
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
        'listing_category_id': ?categoryId,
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
      categories: (json['categories'] as List? ?? const [])
          .cast<_Json>()
          .map(ListingCategory.fromJson)
          .toList(),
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

  Future<void> save(
    ProviderDraft d,
    int? id,
    bool publish, {
    int? categoryId,
  }) async {
    await api.send(
      id == null ? 'POST' : 'PUT',
      '/marketplace/provider-listings${id == null ? '' : '/$id'}',
      authenticated: true,
      body: {
        'category': d.category,
        'listing_category_id': ?categoryId,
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
