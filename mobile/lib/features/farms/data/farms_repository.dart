import '../../../core/network/api_client.dart';
import '../models/farm_record.dart';

typedef _Json = Map<String, Object?>;

class FarmsRepository {
  FarmsRepository(this._api);
  final ApiClient _api;

  Future<FarmsPage> list(int page) async {
    final result = await _api.send(
      'GET',
      '/farms',
      authenticated: true,
      query: {'page': '$page'},
      includeEnvelope: true,
    ) as _Json;
    final meta = result['meta'] as _Json;
    return (
      items: (result['data'] as List).cast<_Json>().map(_farm).toList(),
      page: meta['current_page'] as int,
      lastPage: meta['last_page'] as int,
    );
  }

  Future<FarmRecord> farm(int id) async =>
      _farm(await _api.send('GET', '/farms/$id', authenticated: true) as _Json);
  Future<FieldRecord> field(int farmId, int fieldId) async => _field(
    await _api.send(
      'GET',
      '/farms/$farmId/fields/$fieldId',
      authenticated: true,
    ) as _Json,
  );

  Future<void> saveFarm(int? id, FarmDraft draft) async {
    await _api.send(
      id == null ? 'POST' : 'PUT',
      id == null ? '/farms' : '/farms/$id',
      authenticated: true,
      body: {'name': draft.name.trim(), 'location': draft.location.trim()},
    );
  }

  Future<void> saveField(int farmId, int? id, FieldDraft draft) async {
    final collection = '/farms/$farmId/fields';
    await _api.send(
      id == null ? 'POST' : 'PUT',
      id == null ? collection : '$collection/$id',
      authenticated: true,
      body: {
        'name': draft.name.trim(),
        'location': draft.location.trim(),
        'area': draft.area.trim(),
        'area_unit': draft.unit,
        'soil_notes': draft.soil.trim(),
        'water_notes': draft.water.trim(),
      },
    );
  }

  Future<void> manage(
    int farmId,
    int? fieldId, {
    required bool archive,
    int? fieldCount,
  }) async {
    final path = fieldId == null
        ? '/farms/$farmId'
        : '/farms/$farmId/fields/$fieldId';
    await _api.send(
      archive ? 'POST' : 'DELETE',
      archive ? '$path/archive' : path,
      authenticated: true,
      body: !archive && fieldId == null ? {'fields_count': fieldCount} : null,
    );
  }

  FarmRecord _farm(_Json row) => FarmRecord(
    row['id'] as int,
    row['name'] as String,
    row['location'] as String,
    row['archived'] as bool,
    row['fields_count'] as int,
    ((row['fields'] as List?) ?? []).cast<_Json>().map(_field).toList(),
  );
  FieldRecord _field(_Json row) => FieldRecord(
    row['id'] as int,
    row['farm_id'] as int,
    row['name'] as String,
    row['location'] as String,
    row['area'] as String,
    row['area_unit'] as String,
    row['soil_notes'] as String?,
    row['water_notes'] as String?,
    row['archived'] as bool,
    row['cycles_count'] as int,
    ((row['cycles'] as List?) ?? [])
        .cast<_Json>()
        .map((e) => (id: e['id'] as int, status: e['status'] as String))
        .toList(),
  );
}
