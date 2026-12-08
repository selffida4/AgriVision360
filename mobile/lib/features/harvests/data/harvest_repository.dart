import '../../../core/network/api_client.dart';
import '../models/harvest.dart';

typedef _Json = Map<String, Object?>;

class HarvestRepository {
  HarvestRepository(this.api, this.path);
  final ApiClient api;
  final String path;

  HarvestBalance _balance(_Json data) => HarvestBalance(
    data['harvested_kg'] as String,
    data['remaining_kg'] as String,
    data['remaining_maund'] as String,
    data['loss_kg'] as String?,
  );
  HarvestBatch _batch(_Json data) => HarvestBatch(
    data['id'] as int,
    data['version'] as int,
    data['harvest_date'] as String,
    data['quantity'] as String,
    data['unit'] as String,
    data['grade'] as String?,
    data['notes'] as String?,
    _balance(data['balance'] as _Json),
  );

  Future<HarvestOverview> list(int page) async {
    final result = await api.send(
      'GET',
      path,
      query: {'page': '$page'},
      authenticated: true,
      includeEnvelope: true,
    ) as _Json;
    final meta = result['meta'] as _Json;
    return (
      crop: result['crop'] as String?,
      editable: result['editable'] == true,
      balance: _balance(result['balance'] as _Json),
      items: (result['data'] as List).cast<_Json>().map(_batch).toList(),
      page: meta['current_page'] as int,
      last: meta['last_page'] as int,
    );
  }

  Future<HarvestDetail> detail(int id) async {
    final result = await api.send(
      'GET',
      '$path/$id',
      authenticated: true,
      includeEnvelope: true,
    ) as _Json;
    return (
      crop: result['crop'] as String?,
      editable: result['editable'] == true,
      batch: _batch(result['data'] as _Json),
      history: (result['corrections'] as List)
          .cast<_Json>()
          .map(
            (r) => (
              at: r['at'] as String,
              before: r['before_kg'] as String,
              after: r['after_kg'] as String,
            ),
          )
          .toList(),
    );
  }

  Future<HarvestBatch> save(
    HarvestInput input, {
    int? id,
    int? version,
    required String submissionKey,
  }) async {
    final result = await api.send(
      id == null ? 'POST' : 'PUT',
      id == null ? path : '$path/$id',
      authenticated: true,
      body: {
        'harvest_date': input.date,
        'quantity': input.quantity,
        'unit': input.unit,
        'grade': input.grade,
        'notes': input.notes,
        if (id == null) 'submission_key': submissionKey else 'version': version,
      },
    ) as _Json;
    return _batch(result);
  }
}
