import 'dart:convert';

import 'package:agrivision360/core/network/api_client.dart';
import 'package:agrivision360/features/harvests/data/harvest_repository.dart';
import 'package:agrivision360/features/harvests/presentation/harvest_screen.dart';
import 'package:agrivision360/features/harvests/presentation/loss_screen.dart';
import 'package:agrivision360/features/harvests/presentation/harvest_view_model.dart';
import 'package:agrivision360/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

void main() {
  const balance = {
    'remaining_kg': '80.001',
    'harvested_kg': '80.001',
    'remaining_maund': '2.000025',
    'loss_kg': null,
  };
  const batch = {
    'id': 51,
    'version': 1,
    'harvest_date': '2026-12-08',
    'quantity': '2.000025',
    'unit': 'maund',
    'balance': balance,
  };
  HarvestViewModel model(MockClient client) => HarvestViewModel(
    HarvestRepository(
      ApiClient(
        baseUrl: 'https://example.test/api/v1',
        token: () => 'fixture',
        client: client,
      ),
      '/farms/1/fields/2/cycles/3/harvests',
    ),
    (_) async {},
  );
  for (final locale in ['en', 'ur']) {
    testWidgets(
      '$locale M16 preserves reversed entries and hides repeat reversal',
      (tester) async {
        final vm = model(
          MockClient(
            (request) async => http.Response(
              jsonEncode({
                'data': [
                  {
                    'id': 2,
                    'version': 2,
                    'loss_date': '2026-12-08',
                    'unit': 'kg',
                    'quantity': '5.25',
                    'details': 'Test detail',
                    'reversed_at': '2026-12-08',
                  },
                ],
                'editable': false,
                'balance': balance,
                'meta': {'current_page': 1, 'last_page': 1},
              }),
              200,
            ),
          ),
        );
        await tester.pumpWidget(
          ChangeNotifierProvider.value(
            value: vm,
            child: MaterialApp(
              locale: Locale(locale),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const LossScreen(batch: 51),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final l = AppLocalizations.of(tester.element(find.byType(LossScreen)));
        await tester.scrollUntilVisible(find.text(l.lossReversed), 100);
        expect(find.text(l.reverseLoss), findsNothing);
        expect(find.textContaining('5.25'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
    testWidgets(
      '$locale harvest overview uses the returned original and normalized amounts',
      (tester) async {
        final vm = model(
          MockClient(
            (request) async => http.Response(
              jsonEncode({
                'data': [batch],
                'meta': {'current_page': 1, 'last_page': 1},
                'balance': balance,
                'crop': 'Farmer crop',
                'editable': true,
              }),
              200,
            ),
          ),
        );
        await tester.pumpWidget(
          ChangeNotifierProvider.value(
            value: vm,
            child: MaterialApp(
              locale: Locale(locale),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const HarvestScreen(path: '/harvests'),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final l = AppLocalizations.of(
          tester.element(find.byType(HarvestScreen)),
        );
        expect(find.text(l.recordHarvest), findsOneWidget);
        expect(find.text('Farmer crop'), findsOneWidget);
        expect(find.textContaining('2.000025'), findsWidgets);
        expect(find.textContaining('80.001'), findsWidgets);
        expect(tester.takeException(), isNull);
      },
    );
  }
  test(
    'unknown outcome retry keeps one key and the exact entered amount',
    () async {
      final keys = <String>[];
      final vm = model(
        MockClient((request) async {
          expect(request.headers['Authorization'], 'Bearer fixture');
          final body = jsonDecode(request.body) as Map;
          expect(body['quantity'], '2.000025');
          keys.add(body['submission_key'] as String);
          if (keys.length == 1) throw http.ClientException('offline');
          return http.Response(jsonEncode({'data': batch}), 200);
        }),
      );
      const input = (
        date: '2026-12-08',
        quantity: '2.000025',
        unit: 'maund',
        grade: '',
        notes: '',
      );
      expect(await vm.save(input, null), false);
      expect(vm.error?.code, 'network');
      expect(await vm.save(input, null), true);
      expect(keys[0], keys[1]);
    },
  );
}
