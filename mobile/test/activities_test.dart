import 'dart:convert';

import 'package:agrivision360/core/device/activity_reminders.dart';
import 'package:agrivision360/core/network/api_client.dart';
import 'package:agrivision360/features/activities/data/activities_repository.dart';
import 'package:agrivision360/features/activities/data/reminder_coordinator.dart';
import 'package:agrivision360/features/activities/models/crop_activity.dart';
import 'package:agrivision360/features/activities/presentation/activities_view_model.dart';
import 'package:agrivision360/features/activities/presentation/activity_screens.dart';
import 'package:agrivision360/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class TestDevice extends ActivityReminders {
  final pending = <int, String>{};
  String permission = 'notifications';
  @override
  Future<void> account(String owner) async {
    if (owner.isEmpty) pending.clear();
  }

  @override
  Future<String> sync(
    String owner,
    List<Map<String, Object>> rows, {
    required bool full,
  }) async {
    if (full) pending.clear();
    for (final row in rows) {
      final id = row['id'] as int;
      if (row['active'] == true) {
        pending[id] = row['date'] as String;
      } else {
        pending.remove(id);
      }
    }
    return permission;
  }
}

Map<String, Object?> row(String day, String status, int version) => {
  'id': 5,
  'crop_cycle_id': 3,
  'field_id': 2,
  'farm_id': 1,
  'type': 'irrigation',
  'planned_date': day,
  'status': status,
  'overdue': false,
  'read_only': false,
  'version': version,
};
http.Response response(Object data) =>
    http.Response(jsonEncode({'data': data}), 200);

void main() {
  test('saved activity survives denial; postpone and finish reconcile a single stable ID', () async {
    final device = TestDevice();
    final repo = ActivitiesRepository(
      ApiClient(
        baseUrl: 'https://example.test/api/v1',
        token: () => 'fixture',
        client: MockClient((r) async {
          if (r.url.path.endsWith('/reminders')) return response([]);
          final body = jsonDecode(r.body);
          if (r.url.path.endsWith('/postpone')) {
            expect(body['version'], 1);
            return response(row(body['planned_date'], 'postponed', 2));
          }
          if (r.url.path.endsWith('/complete')) {
            expect(body['version'], 2);
            return response(row('2027-02-01', 'completed', 3));
          }
          if (body['planned_date'] == 'bad') {
            return http.Response(
              '{"errors":{"planned_date":["invalid"]}}',
              422,
            );
          }
          return response(row(body['planned_date'], 'scheduled', 1));
        }),
      ),
    );
    final rem = ReminderCoordinator(repo, device);
    await rem.session('1', 'en');
    final vm = ActivitiesViewModel(repo, rem, (_) async {});
    expect(
      await vm.save(
        const ActivityDraft('irrigation', 'bad', ''),
        farm: 1,
        field: 2,
        cycle: 3,
      ),
      false,
    );
    expect(device.pending, isEmpty);
    expect(
      await vm.save(
        const ActivityDraft('irrigation', '2027-01-01', ''),
        farm: 1,
        field: 2,
        cycle: 3,
      ),
      true,
    );
    expect(rem.access, 'notifications');
    expect(vm.error, isNull);
    expect(vm.record!.status, 'scheduled');
    expect(await vm.change('postpone', '2027-02-01'), true);
    expect(device.pending, {5: '2027-02-01'});
    expect(await vm.change('complete', null), true);
    expect(device.pending, isEmpty);
  });
  for (final lang in ['en', 'ur']) {
    for (final calendar in [true, false]) {
      testWidgets(
        '$lang activity ${calendar ? 'calendar' : 'detail'} renders confirmed data and device permission feedback',
        (t) async {
          final saved = row('2027-01-01', 'scheduled', 1);
          final repo = ActivitiesRepository(
            ApiClient(
              baseUrl: 'https://example.test/api/v1',
              token: () => 'fixture',
              client: MockClient((r) async {
                if (r.url.path.endsWith('/reminders')) return response([saved]);
                if (r.url.path.endsWith('/5')) return response(saved);
                return http.Response(
                  jsonEncode({
                    'data': [saved],
                    'meta': {'current_page': 1, 'last_page': 1},
                  }),
                  200,
                );
              }),
            ),
          );
          final rem = ReminderCoordinator(repo, TestDevice());
          await rem.session('1', lang);
          await t.pumpWidget(
            MultiProvider(
              providers: [
                ChangeNotifierProvider.value(value: rem),
                ChangeNotifierProvider(
                  create: (_) => ActivitiesViewModel(repo, rem, (_) async {}),
                ),
              ],
              child: MaterialApp(
                locale: Locale(lang),
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: calendar
                    ? const ActivityCalendar()
                    : const ActivityScreen(id: 5),
              ),
            ),
          );
          await t.pumpAndSettle();
          final l = AppLocalizations.of(t.element(find.byType(Scaffold).first));
          expect(find.text(l.typeWater), findsOneWidget);
          expect(find.text(l.reminderBlocked), findsOneWidget);
          expect(
            Directionality.of(t.element(find.text(l.typeWater))),
            lang == 'ur' ? TextDirection.rtl : TextDirection.ltr,
          );
        },
      );
    }
  }
}
