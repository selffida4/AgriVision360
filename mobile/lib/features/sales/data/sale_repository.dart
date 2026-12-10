import '../../../core/network/api_client.dart';

typedef Json = Map<String, dynamic>;
typedef SaleBatch = ({int id, String remaining});
typedef SaleLink = ({int id, int batch, String kg});
typedef CostOption = ({
  int id,
  String category,
  String status,
  String cap,
  String available,
});
typedef SaleOptions = ({
  String crop,
  bool editable,
  List<SaleBatch> batches,
  List<SaleLink> offers,
  List<int> listings,
  List<CostOption> costs,
});
typedef BatchLine = ({int id, String quantity, String unit});
typedef CostLine = ({int id, String amount});
typedef SaleDraft = ({
  String buyer,
  String date,
  String quantity,
  String unit,
  String price,
  String basis,
  int? offer,
  int? listing,
  bool complete,
  List<BatchLine> batches,
  List<CostLine> costs,
});

class SaleRecord {
  SaleRecord.fromJson(Json j)
    : id = j['id'],
      buyer = j['buyer'],
      crop = j['crop'] as String?,
      version = j['version'] as int? ?? 1,
      history = [
        for (final a in j['corrections'] ?? [])
          (reason: a['reason'] as String, at: a['at'] as String),
      ],
      editable = j['editable'] == true,
      missing = j['missing_costs'] as String? ?? '',
      confirmedAt = j['costs_confirmed_at'] as String?,
      identified = [
        for (final e in j['identified_expenses'] ?? [])
          (
            id: e['id'] as int,
            category: e['category'] as String,
            status: e['status'] as String,
            resolved: e['resolved'] == true,
          ),
      ],
      date = j['sale_date'].toString().substring(0, 10),
      quantity = j['quantity'],
      unit = j['unit'],
      gross = j['gross_pkr'],
      net = j['net_pkr'],
      allocated = j['allocated_pkr'],
      price = j['price_pkr'],
      basis = j['price_basis'],
      offer = j['offer_id'],
      cycle = j['crop_cycle_id'],
      complete = j['costs_complete'] == true || j['costs_complete'] == 1,
      batches = [
        for (final r in j['batches'] ?? [])
          (
            id: r['harvest_id'] as int,
            quantity: r['quantity'] as String,
            unit: r['unit'] as String,
          ),
      ],
      costs = [
        for (final r in j['costs'] ?? [])
          (id: r['expense_id'] as int, amount: r['amount_pkr'] as String),
      ];
  final int id;
  final String? crop;
  final int version;
  final List<({String reason, String at})> history;
  final bool editable;
  final String missing;
  final String? confirmedAt;
  final List<({int id, String category, String status, bool resolved})>
  identified;
  final int? offer, cycle;
  final bool complete;
  final String buyer, date, quantity, unit, gross;
  final String? net, allocated, price, basis;
  final List<BatchLine> batches;
  final List<CostLine> costs;
}

class CostState {
  CostState.fromJson(Json j)
    : version = j['version'],
      category = j['category'],
      status = j['status'],
      original = j['original_pkr'],
      cap = j['crop_cap_pkr'],
      available = j['available_pkr'],
      allocated = j['allocated_pkr'],
      unallocated = j['unallocated_crop_pkr'],
      sales = [
        for (final r in j['sales'])
          (
            id: r['id'] as int,
            buyer: r['buyer'] as String,
            amount: r['allocated_pkr'] as String?,
          ),
      ];
  final int version;
  final String category,
      status,
      original,
      cap,
      available,
      allocated,
      unallocated;
  final List<({int id, String buyer, String? amount})> sales;
}

class SaleRepository {
  SaleRepository(this.api);
  final ApiClient api;
  Future<List<({int id, String label})>> cycles() async => [
    for (final r
        in await api.send('GET', '/sale-cycles', authenticated: true) as List)
      (
        id: r['id'] as int,
        label:
            '${r['farm']} · ${r['field']} · ${r['crop'] ?? ''} · ${r['season'] ?? ''}',
      ),
  ];
  Future<SaleOptions> options(int cycle, {int? correcting}) async {
    final r = await api.send(
      'GET',
      '/sale-cycles/$cycle/options',
      query: correcting == null ? null : {'correcting_sale': '$correcting'},
      authenticated: true,
    ) as Json;
    return (
      crop: r['crop'] as String? ?? '',
      editable: r['editable'] as bool,
      batches: [
        for (final b in r['batches'])
          (
            id: b['id'] as int,
            remaining:
                (b['allocation_limit_kg'] ?? b['remaining_kg']) as String,
          ),
      ],
      offers: [
        for (final o in r['offers'])
          (
            id: o['id'] as int,
            batch: o['harvest_id'] as int,
            kg: o['quantity_kg'] as String,
          ),
      ],
      listings: [for (final l in r['listings']) l['id'] as int],
      costs: [
        for (final e in r['costs'])
          (
            id: e['id'] as int,
            category: e['category'] as String,
            status: e['status'] as String,
            cap: e['cap_pkr'] as String,
            available: e['available_pkr'] as String,
          ),
      ],
    );
  }

  Future<({List<SaleRecord> rows, int last})> list(int cycle, int page) async {
    final r = await api.send(
      'GET',
      '/sale-cycles/$cycle/sales',
      authenticated: true,
      query: {'page': '$page'},
      includeEnvelope: true,
    ) as Json;
    return (
      rows: (r['data'] as List).cast<Json>().map(SaleRecord.fromJson).toList(),
      last: r['last'] as int,
    );
  }

  Future<SaleRecord> detail(int id) async => SaleRecord.fromJson(
    await api.send('GET', '/sales/$id', authenticated: true) as Json,
  );
  Future<({String gross, String sold, String allocated})> preview(
    int cycle,
    String qty,
    String unit,
    String price,
    String basis,
    List<BatchLine> lines,
  ) async {
    final r = await api.send(
      'POST',
      '/sale-cycles/$cycle/preview',
      authenticated: true,
      body: {
        'quantity': qty,
        'unit': unit,
        'price_pkr': price,
        'price_basis': basis,
        'batches': [
          for (final b in lines) {'quantity': b.quantity, 'unit': b.unit},
        ],
      },
    ) as Json;
    return (
      gross: r['gross_pkr'] as String,
      sold: r['sold_kg'] as String,
      allocated: r['allocated_kg'] as String,
    );
  }

  Future<SaleRecord> confirmCosts(SaleRecord s) async => SaleRecord.fromJson(
    await api.send(
      'POST',
      '/sales/${s.id}/confirm-costs',
      authenticated: true,
      body: {'confirmed': true, 'version': s.version},
    ) as Json,
  );
  Future<SaleRecord> record(
    int cycle,
    SaleDraft d,
    String key, {
    SaleRecord? correcting,
    String reason = '',
    String missing = '',
    List<int> identified = const [],
  }) async => SaleRecord.fromJson(
    await api.send(
      correcting == null ? 'POST' : 'PUT',
      correcting == null
          ? '/sale-cycles/$cycle/sales'
          : '/sales/${correcting.id}',
      authenticated: true,
      idempotencyKey: correcting == null ? key : null,
      body: {
        'confirmed': true,
        'buyer': d.buyer,
        'sale_date': d.date,
        'quantity': d.quantity,
        'unit': d.unit,
        'price_pkr': d.price,
        'price_basis': d.basis,
        'missing_costs': missing,
        'identified_expenses': identified,
        if (correcting == null) ...{
          'offer_id': d.offer,
          'listing_id': d.listing,
          'costs_complete': d.complete,
        } else ...{
          'reason': reason,
          'version': correcting.version,
        },
        'batches': [
          for (final b in d.batches)
            {'harvest_id': b.id, 'quantity': b.quantity, 'unit': b.unit},
        ],
        'costs': [
          for (final c in d.costs) {'expense_id': c.id, 'amount_pkr': c.amount},
        ],
      },
    ) as Json,
  );
  Future<CostState> costState(int cycle, int id) async => CostState.fromJson(
    await api.send(
      'GET',
      '/sale-cycles/$cycle/expenses/$id/sale-allocations',
      authenticated: true,
    ) as Json,
  );
  Future<CostState> saveCosts(
    int cycle,
    int id,
    int version,
    List<CostLine> rows,
  ) async => CostState.fromJson(
    await api.send(
      'PUT',
      '/sale-cycles/$cycle/expenses/$id/sale-allocations',
      authenticated: true,
      body: {
        'version': version,
        'rows': [
          for (final r in rows) {'sale_id': r.id, 'amount_pkr': r.amount},
        ],
      },
    ) as Json,
  );
}
