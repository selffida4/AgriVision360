import '../../../core/network/api_client.dart';

typedef SummaryLine = ({String label, String? value, bool money, bool kg});

class DashboardRepository {
  DashboardRepository(this.api);
  final ApiClient api;
  Future<List<SummaryLine>> read(String section) async {
    final d = await api.send(
      'GET',
      '/dashboard/$section',
      authenticated: true,
      query: section == 'activities'
          ? {'offset_minutes': '${DateTime.now().timeZoneOffset.inMinutes}'}
          : null,
    ) as Map<String, dynamic>;
    final fields = d['statuses'] is Map
        ? (d['statuses'] as Map).cast<String, dynamic>()
        : d;
    return [
      for (final e in fields.entries)
        if (!['loss_kg', 'remaining_maund'].contains(e.key))
          (
            label: e.key,
            value: e.value?.toString(),
            money: e.key.endsWith('_pkr'),
            kg: e.key.endsWith('_kg'),
          ),
    ];
  }
}
