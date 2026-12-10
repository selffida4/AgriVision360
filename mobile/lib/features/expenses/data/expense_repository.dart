import '../../../core/network/api_client.dart';
import '../models/expense.dart';

typedef _Json = Map<String, Object?>;

class ExpenseRepository {
  ExpenseRepository(this.api, this.path);
  final ApiClient api;
  final String path;
  ExpenseRecord _read(_Json r) => (
    id: r['id'] as int,
    version: r['version'] as int,
    cycle: r['crop_cycle_id'] as int,
    shared: r['is_shared'] == true,
    cropAmount: (r['crop_amount_pkr'] ?? r['amount_pkr']) as String,
    input: (
      amount: r['amount_pkr'] as String,
      date: r['expense_date'] as String,
      category: r['category'] as String,
      phase: r['phase'] as String,
      description: r['description'] as String? ?? '',
      status: r['status'] as String,
      activity: r['activity_id'] as int?,
      harvest: r['harvest_id'] as int?,
    ),
  );
  CropBudget _budget(_Json r) => (
    planned: r['planned_pkr'] as String?,
    spent: r['spent_pkr'] as String,
    actualCount: r['actual_count'] as int,
    remaining: r['remaining_pkr'] as String?,
    utilization: r['utilization_pct'] as String?,
    overrun: r['overrun_pkr'] as String?,
    phases: (r['phases'] as Map).cast<String, String>(),
    proportions: (r['phase_percentages'] as Map).cast<String, String>(),
  );
  Future<ExpensePage> list(int number, String? phase) async {
    final r = await api.send(
      'GET',
      path,
      authenticated: true,
      includeEnvelope: true,
      query: {'page': '$number', 'phase': ?phase},
    ) as _Json;
    final meta = r['meta'] as _Json;
    return (
      crop: r['crop'] as String?,
      editable: r['editable'] == true,
      items: (r['data'] as List).cast<_Json>().map(_read).toList(),
      budget: _budget(r['budget'] as _Json),
      page: meta['current_page'] as int,
      last: meta['last_page'] as int,
    );
  }

  Future<ExpenseOptions> options() async {
    final r =
        await api.send('GET', '$path/options', authenticated: true) as _Json;
    return (
      crop: r['crop'] as String?,
      editable: r['editable'] == true,
      defaults: (r['defaults'] as Map).cast<String, String?>(),
      cycles: (r['cycles'] as List)
          .cast<_Json>()
          .map(
            (c) => (
              id: c['id'] as int,
              farmId: c['farm_id'] as int,
              fieldId: c['field_id'] as int,
              label: [
                c['farm'],
                c['field'],
                c['crop'],
                c['season'],
                '#${c['id']}',
              ].whereType<String>().join(' · '),
              editable:
                  c['field_archived'] == null &&
                  c['farm_archived'] == null &&
                  !['completed', 'archived'].contains(c['status']),
            ),
          )
          .toList(),
      activities: (r['activities'] as List)
          .cast<_Json>()
          .map(
            (a) => (
              id: a['id'] as int,
              label: a['planned_date'] as String,
              type: a['type'] as String?,
            ),
          )
          .toList(),
      harvests: (r['harvests'] as List)
          .cast<_Json>()
          .map(
            (h) => (
              id: h['id'] as int,
              label: h['harvest_date'] as String,
              type: null as String?,
            ),
          )
          .toList(),
    );
  }

  Future<AllocationState> allocation(int id) async {
    final r = await api.send(
      'GET',
      '$path/$id/crop-shares',
      authenticated: true,
    ) as _Json;
    return (
      amount: r['amount_pkr'] as String,
      allocated: r['allocated_pkr'] as String,
      unallocated: r['unallocated_pkr'] as String,
      status: r['status'] as String,
      version: r['version'] as int,
      shares: (r['shares'] as List)
          .cast<_Json>()
          .map(
            (s) => (
              cycle: s['cycle_id'] as int,
              amount: s['amount_pkr'] as String,
            ),
          )
          .toList(),
    );
  }

  Future<void> saveShares(int id, int version, List<CropShare> shares) async {
    await api.send(
      'PUT',
      '$path/$id/crop-shares',
      authenticated: true,
      body: {
        'version': version,
        'shares': shares
            .map((s) => {'cycle_id': s.cycle, 'amount_pkr': s.amount})
            .toList(),
      },
    );
  }

  Future<ExpenseRecord> detail(int id) async =>
      _read(await api.send('GET', '$path/$id', authenticated: true) as _Json);
  Future<ExpenseRecord> save(
    ExpenseInput v,
    String key,
    ExpenseRecord? original, {
    bool shared = false,
  }) async => _read(
    await api.send(
      original == null ? 'POST' : 'PUT',
      original == null ? path : '$path/${original.id}',
      authenticated: true,
      body: {
        'amount_pkr': v.amount,
        'expense_date': v.date,
        'category': v.category,
        'phase': v.phase,
        'description': v.description,
        'status': v.status,
        'activity_id': v.activity,
        'harvest_id': v.harvest,
        if (original == null) 'is_shared': shared,
        if (original == null)
          'submission_key': key
        else
          'version': original.version,
      },
    ) as _Json,
  );
  Future<ExpenseRecord> confirm(ExpenseRecord original, String amount) async =>
      _read(
        await api.send(
          'POST',
          '$path/${original.id}/confirm-actual',
          authenticated: true,
          body: {'amount_pkr': amount, 'version': original.version},
        ) as _Json,
      );
  Future<ExpenseRecord> notIncurred(ExpenseRecord row, String reason) async {
    await api.send(
      'POST',
      '/reports/estimates/${row.id}/not-incurred',
      authenticated: true,
      body: {'confirmed': true, 'reason': reason, 'version': row.version},
    );
    return detail(row.id);
  }
}
