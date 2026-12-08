import 'dart:convert';

import 'package:agrivision360/core/network/api_client.dart';
import 'package:agrivision360/features/cycles/data/cycles_repository.dart';
import 'package:agrivision360/features/cycles/presentation/cycle_editor.dart';
import 'package:agrivision360/features/cycles/presentation/cycle_screen.dart';
import 'package:agrivision360/features/cycles/presentation/cycles_view_model.dart';
import 'package:agrivision360/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

void main() {
  for (final locale in ['en', 'ur']) {
    final record = {
      'id': 3,
      'crop': 'Wheat test',
      'season': 'Rabi',
      'sowing_date': '2026-11-01',
      'expected_quantity': '2.000025',
      'quantity_unit': 'maund',
      'budget_pkr': '15000.10',
      'status': 'planned',
      'harvesting_complete': false,
    };
    CyclesViewModel vm() => CyclesViewModel(
      CyclesRepository(
        ApiClient(
          baseUrl: 'https://example.test/api/v1',
          token: () => 'fixture',
          client: MockClient((r) async {
            if (r.method == 'PUT') {
              expect(jsonDecode(r.body)['expected_quantity'], '2.000025');
              return http.Response(
                '{"errors":{"budget_pkr":["invalid"]}}',
                422,
              );
            }
            if (r.url.path.endsWith('/3')) {
              return http.Response(jsonEncode({'data': record}), 200);
            }
            return http.Response(
              jsonEncode({
                'data': [record],
                'crop_suggestions': ['wheat', 'rice'],
                'meta': {'current_page': 1, 'last_page': 1},
              }),
              200,
            );
          }),
        ),
        7,
        9,
      ),
      (_) async {},
    );
    Widget wrap(Widget child) => ChangeNotifierProvider(
      create: (_) => vm(),
      child: MaterialApp(
        locale: Locale(locale),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: child,
      ),
    );
    testWidgets(
      '$locale cycle detail labels confirmed and missing planning values',
      (t) async {
        await t.pumpWidget(
          wrap(
            const CycleScreen(
              id: 3,
              path: '/farm/7/fields/9/cycles',
              readOnly: false,
            ),
          ),
        );
        await t.pumpAndSettle();
        final l = AppLocalizations.of(t.element(find.byType(CycleScreen)));
        expect(find.text(l.notRecorded), findsWidgets);
        await t.scrollUntilVisible(find.text(l.budgetHeading), 180);
        expect(find.textContaining('15,000.10'), findsOneWidget);
        expect(find.textContaining('2.000025'), findsOneWidget);
      },
    );
    testWidgets(
      '$locale cycle editor preserves free text and decimal precision on rejection',
      (t) async {
        await t.pumpWidget(wrap(const CycleEditor(id: 3)));
        await t.pumpAndSettle();
        final l = AppLocalizations.of(t.element(find.byType(CycleEditor)));
        expect(find.text('Wheat test'), findsOneWidget);
        final save = find.text(l.farmSave);
        await t.scrollUntilVisible(
          save,
          220,
          scrollable: find.byType(Scrollable).first,
        );
        await t.tap(save);
        await t.pumpAndSettle();
        expect(find.text(l.checkFarmValue), findsOneWidget);
        await t.scrollUntilVisible(
          find.text('Wheat test'),
          -220,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Wheat test'), findsOneWidget);
      },
    );
  }
}
