import '../../../core/network/api_client.dart';

typedef OfferInput = ({
  String quantity,
  String unit,
  String price,
  String basis,
  int? minutes,
  Map<String, String?> costs,
  String? buyer,
  String? contact,
});
typedef MarketNotice = ({
  int id,
  String event,
  String type,
  int target,
  bool read,
  String? reportReason,
  DateTime at,
});

class Offer {
  Offer.fromJson(Map<String, dynamic> r)
    : id = r['id'],
      saleCycle = r['sale_cycle_id'] as int?,
      listing = r['listing_id'],
      title = r['title'],
      status = r['status'],
      source = r['source'],
      quantity = r['quantity'],
      unit = r['unit'],
      kg = r['quantity_kg'],
      price = r['price_pkr'],
      basis = r['price_basis'],
      remaining = r['remaining_kg'],
      expires = DateTime.parse(
        '${r['expires_at'].toString().replaceFirst(' ', 'T')}Z',
      ).toLocal(),
      reason = r['ended_reason'],
      buyer = r['buyer_name'],
      contact = r['buyer_contact'],
      costs = Map<String, String?>.from(r['estimated_costs'] as Map),
      history = [
        for (final h in (r['history'] as List? ?? []))
          (status: h['status'] as String, at: h['created_at'] as String),
      ],
      actions = [
        for (final k in ['accept', 'decline', 'withdraw', 'cancel'])
          if (r['can_$k'] == true) k,
      ];
  final int id, listing;
  final int? saleCycle;
  final String title, status, source, quantity, unit, kg, price, basis;
  final String? remaining, reason, buyer, contact;
  final DateTime expires;
  final Map<String, String?> costs;
  final List<({String status, String at})> history;
  final List<String> actions;
}

class OfferRepository {
  OfferRepository(this.api);
  final ApiClient api;
  Future<({List<Offer> rows, int last, int total})> page(
    int page,
    String status,
    String listing,
  ) async {
    final r = await api.send(
      'GET',
      '/marketplace/offers',
      authenticated: true,
      includeEnvelope: true,
      query: {
        'page': '$page',
        if (status.isNotEmpty) 'status': status,
        if (listing.isNotEmpty) 'listing_id': listing,
      },
    ) as Map;
    return (
      rows: (r['data'] as List)
          .cast<Map<String, dynamic>>()
          .map(Offer.fromJson)
          .toList(),
      last: r['last_page'] as int,
      total: r['total'] as int,
    );
  }

  Future<Offer> get(int id) async => Offer.fromJson(
    await api.send('GET', '/marketplace/offers/$id', authenticated: true)
        as Map<String, dynamic>,
  );
  Future<void> post(int id, OfferInput v, String key) async {
    await api.send(
      'POST',
      '/marketplace/listings/$id/offers',
      authenticated: true,
      body: {
        'quantity': v.quantity,
        'unit': v.unit,
        'price_pkr': v.price,
        'price_basis': v.basis,
        if (v.minutes != null) 'valid_minutes': v.minutes,
        if (v.buyer != null) 'buyer_name': v.buyer,
        if (v.contact != null) 'buyer_contact': v.contact,
        'estimated_costs': v.costs,
        'submission_key': key,
      },
    );
  }

  Future<Offer> change(int id, String action) async => Offer.fromJson(
    await api.send(
      'POST',
      '/marketplace/offers/$id/$action',
      authenticated: true,
      body: {'confirmed': true},
    ) as Map<String, dynamic>,
  );
  Future<({List<MarketNotice> rows, int last})> notices(int page) async {
    final r = await api.send(
      'GET',
      '/marketplace/notifications',
      authenticated: true,
      includeEnvelope: true,
      query: {'page': '$page'},
    ) as Map;
    return (
      rows: [
        for (final v in r['data'] as List)
          (
            id: v['id'] as int,
            event: v['moderation_action'] is String
                ? "moderation_${v['moderation_action']}"
                : v['event'] as String,
            type: (v['destination_type'] ?? v['target_type']) as String,
            target: (v['destination_id'] ?? v['target_id']) as int,
            reportReason: v['report_reason'] as String?,
            read: v['read_at'] != null,
            at: DateTime.parse(
              '${(v['created_at'] as String).replaceFirst(' ', 'T')}Z',
            ).toLocal(),
          ),
      ],
      last: r['last_page'] as int,
    );
  }

  Future<void> read(int id) async {
    await api.send(
      'PUT',
      '/marketplace/notifications/$id/read',
      authenticated: true,
    );
  }
}
