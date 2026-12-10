import '../../../core/network/api_client.dart';

typedef ReportChoice = ({int id, String label, String? season});

class CropReportData {
  CropReportData.fromJson(Map<String, dynamic> r)
    : title = (r['crop'] ?? r['season'] ?? '') as String,
      isFinal = r['final'] == true,
      scope = [
        r['farm'],
        r['field'],
        r['crop'],
        r['season'],
      ].whereType<String>().join(' · '),
      variance = r['harvest_variance'] == null
          ? null
          : Map<String, String>.from(r['harvest_variance'] as Map),
      missingBudgets = r['budget']['missing_plans'] as int? ?? 0,
      status = r['status'] as String?,
      revenue = r['revenue_pkr'],
      net = r['sale_net_pkr'],
      result = r['result_pkr'],
      allocated = r['allocated_selling_pkr'],
      unsold = r['unsold_kg'],
      stock = Map<String, String>.from(r['stock']),
      phases = Map<String, String>.from(r['budget']['phases']),
      planned = r['budget']['planned_pkr'],
      spent = r['budget']['spent_pkr'],
      remaining = r['budget']['remaining_pkr'],
      utilization = r['budget']['utilization_pct'],
      overrun = r['budget']['overrun_pkr'],
      actualCount = r['budget']['actual_count'],
      harvestCount = r['harvest_count'],
      saleCount = r['sale_count'],
      incompleteSales = List<int>.from(r['incomplete_sales']),
      estimates = [
        for (final e in r['estimates'] ?? [])
          '#${e['id']} · ${e['amount_pkr']}',
      ],
      seasonEstimate = r['estimated_pkr'],
      shared = [
        for (final e in r['shared'])
          (
            id: e['expense_id'] as int,
            original: e['original_pkr'] as String,
            unallocated: e['unallocated_pkr'] as String,
          ),
      ],
      cycles = [
        for (final c in r['cycles'] ?? [])
          (
            id: c['id'] as int,
            name: c['crop'] as String? ?? '',
            status: c['status'] as String,
          ),
      ];
  final String title, revenue, net, result, allocated, spent, unsold;
  final String? status,
      planned,
      remaining,
      utilization,
      overrun,
      seasonEstimate;
  final bool isFinal;
  final String scope;
  final Map<String, String>? variance;
  final int missingBudgets;
  final int actualCount, harvestCount, saleCount;
  final Map<String, String> stock, phases;
  final List<int> incompleteSales;
  final List<String> estimates;
  final List<({int id, String original, String unallocated})> shared;
  final List<({int id, String name, String status})> cycles;
}

class Readiness {
  Readiness.fromJson(Map<String, dynamic> r)
    : report = CropReportData.fromJson(r['report']),
      harvested = r['report']['harvesting_complete'],
      archived = r['archived'],
      listings = List<int>.from(r['active_listings']),
      offers = List<int>.from(r['accepted_offers']);
  final CropReportData report;
  final bool harvested, archived;
  final List<int> listings, offers;
}

class ReportRepository {
  ReportRepository(this.api);
  final ApiClient api;
  Future<List<CropAdviceItem>> advice(CropAdviceItem? dismiss) async {
    final offset = DateTime.now().timeZoneOffset.inMinutes;
    final rows = await api.send(
      dismiss == null ? 'GET' : 'POST',
      dismiss == null ? '/recommendations' : '/recommendations/dismiss',
      authenticated: true,
      query: {'offset_minutes': '$offset'},
      body: dismiss == null
          ? null
          : {'identity': dismiss.id, 'facts_hash': dismiss.hash},
    ) as List;
    return rows
        .cast<Map<String, dynamic>>()
        .map(CropAdviceItem.fromJson)
        .toList();
  }

  Future<List<ReportChoice>> choices() async => [
    for (final c
        in await api.send('GET', '/reports/crops', authenticated: true) as List)
      (
        id: c['id'] as int,
        label: [
          c['farm'],
          c['field'],
          c['crop'] ?? '#${c['id']}',
          c['season'] ?? '',
        ].join(' · '),
        season: c['season'] as String?,
      ),
  ];
  Future<CropReportData> read(int id, String? season) async =>
      CropReportData.fromJson(
        await api.send(
          'GET',
          season == null ? '/reports/crops/$id' : '/reports/season',
          authenticated: true,
          query: season == null ? null : {'season': season},
        ) as Map<String, dynamic>,
      );
  Future<Readiness> ready(int id) async => Readiness.fromJson(
    await api.send('GET', '/reports/crops/$id/closure', authenticated: true)
        as Map<String, dynamic>,
  );
}

class CropAdviceItem {
  CropAdviceItem.fromJson(Map<String, dynamic> r)
    : id = r['identity'],
      hash = r['facts_hash'],
      rule = r['rule'],
      crop = r['crop'] ?? '',
      path = r['action'],
      date = r['facts']['planned_date'],
      activity = r['facts']['activity_id'],
      planned = r['facts']['planned_pkr'],
      actual = r['facts']['actual_pkr'],
      overrun = r['facts']['overrun_pkr'],
      missing = r['facts']['missing'],
      expense = r['facts']['expense_id'],
      estimate = r['facts']['estimated_pkr'],
      sale = r['facts']['sale_id'],
      note = r['facts']['note'];
  final String id, hash, rule, crop, path;
  final String? date, planned, actual, overrun, missing, estimate, note;
  final int? activity, expense, sale;
}
