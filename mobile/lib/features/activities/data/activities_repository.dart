import '../../../core/network/api_client.dart';
import '../models/crop_activity.dart';

typedef _Json = Map<String, Object?>;

class ActivitiesRepository {
  ActivitiesRepository(this._api);
  final ApiClient _api;
  Map<String, String> get _zone => {
    'offset_minutes': '${DateTime.now().timeZoneOffset.inMinutes}',
  };
  CropActivity _read(_Json j) => CropActivity(
    id: j['id'] as int,
    cycleId: j['crop_cycle_id'] as int,
    farmId: j['farm_id'] as int,
    fieldId: j['field_id'] as int,
    version: j['version'] as int,
    type: j['type'] as String,
    date: j['planned_date'] as String,
    status: j['status'] as String,
    overdue: j['overdue'] as bool,
    readOnly: j['read_only'] as bool,
    description: j['description'] as String?,
    completed: j['completion_date'] as String?,
  );
  Future<ActivityPage> list({
    int? cycle,
    String? date,
    String? status,
    int page = 1,
  }) async {
    final j = await _api.send(
      'GET',
      '/activities',
      authenticated: true,
      includeEnvelope: true,
      query: {
        ..._zone,
        'page': '$page',
        if (cycle != null) 'cycle': '$cycle',
        'date': ?date,
        'status': ?status,
      },
    ) as _Json;
    final m = j['meta'] as _Json;
    return (
      items: (j['data'] as List).cast<_Json>().map(_read).toList(),
      page: m['current_page'] as int,
      last: m['last_page'] as int,
    );
  }

  Future<List<CropActivity>> reminders() async => (await _api.send(
    'GET',
    '/activities/reminders',
    authenticated: true,
    query: _zone,
  ) as List).cast<_Json>().map(_read).toList();
  Future<CropActivity> get(int id) async => _read(
    await _api.send('GET', '/activities/$id', authenticated: true, query: _zone)
        as _Json,
  );
  Future<CropActivity> save(
    ActivityDraft draft, {
    int? farm,
    int? field,
    int? cycle,
    CropActivity? old,
  }) async {
    final path = old == null
        ? '/farms/$farm/fields/$field/cycles/$cycle/activities'
        : '/activities/${old.id}';
    return _read(
      await _api.send(
        old == null ? 'POST' : 'PUT',
        path,
        authenticated: true,
        body: {
          ..._zone,
          'type': draft.type,
          'planned_date': draft.date,
          'description': draft.description,
          if (old != null) 'version': old.version,
        },
      ) as _Json,
    );
  }

  Future<CropActivity> change(
    CropActivity old,
    String action,
    String? date,
  ) async => _read(
    await _api.send(
      'POST',
      '/activities/${old.id}/$action',
      authenticated: true,
      body: {..._zone, 'version': old.version, 'planned_date': ?date},
    ) as _Json,
  );
}
