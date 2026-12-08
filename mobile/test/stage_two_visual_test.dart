import 'dart:convert';

import 'package:agrivision360/core/network/api_client.dart';
import 'package:agrivision360/core/theme/app_theme.dart';
import 'package:agrivision360/features/activities/data/activities_repository.dart';
import 'package:agrivision360/features/activities/data/reminder_coordinator.dart';
import 'package:agrivision360/features/activities/presentation/activities_view_model.dart';
import 'package:agrivision360/features/activities/presentation/activity_screens.dart';
import 'package:agrivision360/features/cycles/data/cycles_repository.dart';
import 'package:agrivision360/features/cycles/presentation/cycle_screen.dart';
import 'package:agrivision360/features/cycles/presentation/cycles_view_model.dart';
import 'package:agrivision360/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'activities_test.dart' show TestDevice;

enum Scene { crop, agenda, empty, error }

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final lang in ['en', 'ur']) {
    for (final scene in Scene.values) {
      testWidgets('$lang ${scene.name} at handset and large text sizes', (
        t,
      ) async {
        t.view.devicePixelRatio = 1;
        t.view.physicalSize = const Size(390, 844);
        addTearDown(t.view.resetDevicePixelRatio);
        addTearDown(t.view.resetPhysicalSize);
        final requests = <Uri>[];
        final now = DateTime.now();
        final today = DateTime(now.year, now.month, now.day);
        final filteredDay = today.toIso8601String().split('T').first;
        final records = [
          for (final (index, type, status, offset) in [
            (1, 'irrigation', 'scheduled', 0),
            (2, 'field_preparation', 'completed', 0),
            (3, 'planting', 'postponed', 1),
            (4, 'pest_management', 'cancelled', 1),
          ])
            {
              'id': index,
              'farm_id': 1,
              'field_id': 2,
              'crop_cycle_id': 3,
              'type': type,
              'version': 1,
              'planned_date': DateTime(
                now.year,
                now.month,
                now.day + offset,
              ).toIso8601String().split('T').first,
              'status': status,
              'overdue': false,
              'read_only': false,
            },
        ];
        bool retrySucceeds = false;
        final api = ApiClient(
          baseUrl: 'https://example.test/api/v1',
          token: () => 'fixture',
          client: MockClient((r) async {
            requests.add(r.url);
            if (r.url.path.endsWith('/cycles/3')) {
              return http.Response(
                jsonEncode({
                  'data': {
                    'id': 3,
                    'crop': 'wheat',
                    'variety': null,
                    'season': 'Rabi',
                    'sowing_date': '2026-11-01',
                    'expected_quantity': '2.000025',
                    'expected_kg': '80.001',
                    'quantity_unit': 'maund',
                    'budget_pkr': '15000.10',
                    'status': 'harvested',
                    'harvesting_complete': true,
                  },
                }),
                200,
              );
            }
            if (r.url.path.endsWith('/reminders')) {
              return http.Response('{"data":[]}', 200);
            }
            if (scene == Scene.error && !retrySucceeds) {
              throw http.ClientException('Offline');
            }
            final query = r.url.queryParameters;
            return http.Response(
              jsonEncode({
                'data': scene == Scene.empty
                    ? []
                    : records
                          .where(
                            (a) =>
                                (query['date'] == null ||
                                    query['date'] == a['planned_date']) &&
                                (query['status'] == null ||
                                    query['status'] == a['status']),
                          )
                          .toList(),
                'meta': {'current_page': 1, 'last_page': 1},
              }),
              200,
            );
          }),
        );
        final repo = ActivitiesRepository(api),
            device = TestDevice()..permission = 'ready';
        final reminders = ReminderCoordinator(repo, device);
        Widget app(double scale) {
          final theme = buildAppTheme(Locale(lang));
          return MultiProvider(
            providers: [
              ChangeNotifierProvider.value(value: reminders),
              ChangeNotifierProvider(
                create: (_) =>
                    ActivitiesViewModel(repo, reminders, (_) async {}),
              ),
              ChangeNotifierProvider(
                create: (_) =>
                    CyclesViewModel(CyclesRepository(api, 1, 2), (_) async {}),
              ),
            ],
            child: MaterialApp(
              locale: Locale(lang),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              theme: theme,
              builder: (c, child) => MediaQuery(
                data: MediaQuery.of(c).copyWith(
                  textScaler: TextScaler.linear(scale),
                  disableAnimations: scale > 1,
                ),
                child: child!,
              ),
              home: scene == Scene.crop
                  ? const CycleScreen(
                      path: '/farm/1/fields/2/cycles',
                      id: 3,
                      readOnly: false,
                    )
                  : const ActivityCalendar(
                      cycle: 3,
                      createPath: '/farm/1/fields/2/cycles/3/calendar/new',
                    ),
            ),
          );
        }

        await t.pumpWidget(app(1));
        await t.pumpAndSettle();
        final l = AppLocalizations.of(t.element(find.byType(Scaffold)));
        expect(t.takeException(), isNull);
        t.view.physicalSize = const Size(320, 640);
        await t.pumpWidget(app(1.6));
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
        if (scene == Scene.crop) {
          expect(find.textContaining('2.000025'), findsOneWidget);
          expect(find.textContaining('80.001'), findsOneWidget);
          await t.scrollUntilVisible(find.textContaining('15,000.10'), 120);
          expect(find.textContaining('15,000.10'), findsOneWidget);
        } else if (scene == Scene.empty) {
          await t.scrollUntilVisible(
            find.text(l.activityEmpty),
            120,
            scrollable: find.byType(Scrollable).first,
          );
        } else if (scene == Scene.error) {
          retrySucceeds = true;
          await t.dragUntilVisible(
            find.text(l.retry).hitTestable(),
            find.byType(ListView).first,
            const Offset(0, -120),
          );
          await t.tap(find.text(l.retry));
          await t.pumpAndSettle();
          expect(find.text(l.retry), findsNothing);
        } else {
          t.view.physicalSize = const Size(390, 844);
          await t.pumpWidget(app(1));
          await t.pumpAndSettle();
          await t.tap(find.text('${today.day}').first);
          await t.pumpAndSettle();
          expect(
            requests
                .lastWhere((u) => u.path.endsWith('/activities'))
                .queryParameters['date'],
            filteredDay,
          );
          await t.tap(find.text(l.anyDate));
          await t.pumpAndSettle();
          expect(
            requests
                .lastWhere((u) => u.path.endsWith('/activities'))
                .queryParameters
                .containsKey('date'),
            isFalse,
          );
        }
        expect(t.takeException(), isNull);
      });
    }
  }
}
