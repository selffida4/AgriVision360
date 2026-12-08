import '../../../core/network/api_client.dart';
import '../models/crop_cycle.dart';

typedef Json = Map<String, Object?>;

class CyclesRepository {
  CyclesRepository(this._api, this.farmId, this.fieldId);
  final ApiClient _api;
  final int farmId, fieldId;
  String get path => '/farms/$farmId/fields/$fieldId/cycles';

  Future<CyclePage> list(int page) async {
    final json = await _api.send(
      'GET',
      path,
      authenticated: true,
      query: {'page': '$page'},
      includeEnvelope: true,
    ) as Json;
    final meta = json['meta'] as Json;
    return (
      items: (json['data'] as List).cast<Json>().map(_read).toList(),
      suggestions: (json['crop_suggestions'] as List).cast<String>(),
      page: meta['current_page'] as int,
      last: meta['last_page'] as int,
      parentArchived: json['parent_archived'] == true,
    );
  }

  Future<CropCycle> get(int id) async =>
      _read(await _api.send('GET', '$path/$id', authenticated: true) as Json);
  Future<CropCycle> save(int? id, CropPlan plan) async => _read(
    await _api.send(
      id == null ? 'POST' : 'PUT',
      id == null ? path : '$path/$id',
      authenticated: true,
      body: {
        'crop': plan.crop,
        'variety': plan.variety,
        'season': plan.season,
        'sowing_date': plan.sowingDate,
        'expected_harvest_date': plan.expectedDate,
        'expected_quantity': plan.quantity,
        'quantity_unit': plan.unit,
        'budget_pkr': plan.budget,
      },
    ) as Json,
  );
  Future<CropCycle> change(int id, String action) async => _read(
    await _api.send('POST', '$path/$id/$action', authenticated: true) as Json,
  );

  CropCycle _read(Json data) => CropCycle(
    id: data['id'] as int,
    status: data['status'] as String,
    harvestingComplete: data['harvesting_complete'] as bool,
    parentArchived: data['parent_archived'] == true,
    crop: data['crop'] as String?,
    variety: data['variety'] as String?,
    season: data['season'] as String?,
    sowingDate: data['sowing_date'] as String?,
    expectedDate: data['expected_harvest_date'] as String?,
    quantity: data['expected_quantity'] as String?,
    expectedKg: data['expected_kg'] as String?,
    recordedKg: data['recorded_harvest_kg'] as String?,
    actualSpent: (data['actual_budget'] as Json?)?['spent_pkr'] as String?,
    farmName: data['farm_name'] as String?,
    fieldName: data['field_name'] as String?,
    allowedActions:
        (data['allowed_actions'] as List?)?.cast<String>() ?? const [],
    unit: data['quantity_unit'] as String?,
    budget: data['budget_pkr'] as String?,
  );
}
