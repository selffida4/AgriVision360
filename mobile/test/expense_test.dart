import 'dart:convert';

import 'package:agrivision360/core/network/api_client.dart';
import 'package:agrivision360/features/expenses/data/expense_repository.dart';
import 'package:agrivision360/features/expenses/presentation/expense_editor.dart';
import 'package:agrivision360/features/expenses/presentation/crop_share_screen.dart';
import 'package:agrivision360/features/expenses/presentation/expense_screen.dart';
import 'package:agrivision360/features/expenses/presentation/expense_view_model.dart';
import 'package:agrivision360/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

void main() {
  const options = {
    'crop': 'Test crop',
    'editable': true,
    'cycles': [
      {
        'id': 7,
        'farm_id': 1,
        'field_id': 2,
        'crop': 'Test crop',
        'farm': 'QA',
        'field': 'F',
        'status': 'growing',
      },
    ],
    'defaults': {'labour': 'cultivation', 'other': null},
    'activities': [],
    'harvests': [],
  };
  const budget = {
    'planned_pkr': '200000.00',
    'spent_pkr': '120000.00',
    'actual_count': 3,
    'remaining_pkr': '80000.00',
    'utilization_pct': '60.00',
    'overrun_pkr': '0.00',
    'phases': {
      'cultivation': '100000.00',
      'harvest_post_harvest': '12000.00',
      'selling': '8000.00',
    },
    'phase_percentages': {
      'cultivation': '83.33',
      'harvest_post_harvest': '10.00',
      'selling': '6.67',
    },
  };
  for (final locale in ['en', 'ur']) {
    testWidgets(
      '$locale M32 shows a row error, keeps the draft on conflict and retries with the refreshed version',
      (t) async {
        var version = 2, attempts = 0;
        final api = ApiClient(
          baseUrl: 'https://example.test/api/v1',
          token: () => 'fixture',
          client: MockClient((request) async {
            if (request.url.path.endsWith('/options')) {
              return http.Response(jsonEncode({'data': options}), 200);
            }
            if (request.method == 'GET') {
              return http.Response(
                jsonEncode({
                  'data': {
                    'amount_pkr': version == 2 ? '15000.00' : '14000.00',
                    'allocated_pkr': '9000.00',
                    'unallocated_pkr': version == 2 ? '6000.00' : '5000.00',
                    'status': 'estimated',
                    'version': version,
                    'shares': [
                      {'cycle_id': 7, 'amount_pkr': '9000.00'},
                    ],
                  },
                }),
                200,
              );
            }
            final body = jsonDecode(request.body) as Map;
            attempts++;
            expect(
              body['shares'][0]['amount_pkr'],
              attempts == 1 ? '16000.00' : '8500.10',
            );
            if (attempts == 1) {
              return http.Response(
                '{"errors":{"shares.0.amount_pkr":["Over cap"]}}',
                422,
              );
            }
            if (attempts == 2) {
              version = 3;
              return http.Response('{"code":"stale_version"}', 409);
            }
            expect(body['version'], 3);
            return http.Response('{"data":{}}', 200);
          }),
        );
        final vm = ExpenseViewModel(
          ExpenseRepository(api, '/expenses'),
          (_) async {},
        );
        final router = GoRouter(
          routes: [
            GoRoute(
              path: '/',
              builder: (_, _) => const Scaffold(),
              routes: [
                GoRoute(
                  path: 'shares',
                  builder: (_, _) => ChangeNotifierProvider.value(
                    value: vm,
                    child: const CropShareScreen(id: 1),
                  ),
                ),
              ],
            ),
          ],
        );
        addTearDown(router.dispose);
        await t.pumpWidget(
          MaterialApp.router(
            routerConfig: router,
            locale: Locale(locale),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        );
        router.push('/shares');
        await t.pumpAndSettle();
        final l = AppLocalizations.of(t.element(find.byType(CropShareScreen)));
        expect(find.text(l.expEstimatedOne), findsOneWidget);
        final input = find.byType(TextFormField).last;
        Future<void> edit(String value) async {
          await Scrollable.ensureVisible(t.element(input), alignment: 0.5);
          await t.pumpAndSettle();
          await t.enterText(input, value);
        }

        Future<void> save() async {
          await t.tap(find.text(l.farmSave));
          await t.pumpAndSettle();
        }

        await edit('16000.00');
        await save();
        expect(find.text(l.shareLimit), findsOneWidget);
        await edit('8500.10');
        await save();
        expect(find.textContaining('14,000.00'), findsOneWidget);
        expect(find.text('8500.10'), findsOneWidget);
        await save();
        expect(find.byType(CropShareScreen), findsNothing);
        expect(attempts, 3);
        expect(t.takeException(), isNull);
      },
    );
    Widget host(Widget child) {
      final api = ApiClient(
        baseUrl: 'https://example.test/api/v1',
        token: () => 'fixture',
        client: MockClient((r) async {
          final result = r.url.path.endsWith('/options')
              ? {'data': options}
              : {
                  'data': [],
                  'meta': {'current_page': 1, 'last_page': 1},
                  'crop': 'Test crop',
                  'editable': true,
                  'budget': budget,
                };
          return http.Response(jsonEncode(result), 200);
        }),
      );
      return ChangeNotifierProvider(
        create: (_) =>
            ExpenseViewModel(ExpenseRepository(api, '/expenses'), (_) async {}),
        child: MaterialApp(
          locale: Locale(locale),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: child,
        ),
      );
    }

    testWidgets('$locale M26 renders the AT-28 actual-only server summary', (
      t,
    ) async {
      await t.pumpWidget(
        host(const ExpenseScreen(path: '/expenses', cycle: 7)),
      );
      await t.pumpAndSettle();
      expect(find.textContaining('80,000.00'), findsOneWidget);
      expect(find.textContaining('60.00%'), findsOneWidget);
      expect(find.textContaining('120,000.00'), findsOneWidget);
      expect(find.textContaining('200,000.00'), findsOneWidget);
      final l = AppLocalizations.of(t.element(find.byType(ExpenseScreen)));
      await t.scrollUntilVisible(find.text(l.expEstimate), 250);
      expect(find.text(l.expActual), findsOneWidget);
      expect(t.takeException(), isNull);
    });
    testWidgets('$locale M27 category default, explicit override and Other', (
      t,
    ) async {
      await t.pumpWidget(host(const ExpenseEditor()));
      await t.pumpAndSettle();
      final l = AppLocalizations.of(t.element(find.byType(ExpenseEditor)));
      Future<void> choose(String label, String value) async {
        final field = find.byWidgetPredicate(
          (w) => w is InputDecorator && w.decoration.labelText == label,
        );
        await Scrollable.ensureVisible(t.element(field), alignment: 0.45);
        await t.pumpAndSettle();
        await t.tap(field);
        await t.pumpAndSettle();
        await t.tap(find.text(value).last);
        await t.pumpAndSettle();
      }

      await choose(l.expCategory, l.costLabour);
      expect(find.text(l.costCultivation), findsOneWidget);
      await choose(l.expPhase, l.costSelling);
      expect(find.text(l.costSelling), findsOneWidget);
      await choose(l.expCategory, l.costOther);
      expect(find.text(l.costSelling), findsNothing);
      expect(t.takeException(), isNull);
    });
  }
}
