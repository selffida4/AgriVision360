import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:agrivision360/core/network/api_client.dart';
import 'package:agrivision360/features/marketplace/data/market_repository.dart';
import 'package:agrivision360/features/marketplace/presentation/market_labels.dart';
import 'package:agrivision360/features/marketplace/presentation/market_screens.dart';
import 'package:agrivision360/features/marketplace/presentation/market_view_model.dart';
import 'package:agrivision360/l10n/app_localizations.dart';

void main() {
  const units = {
    'machinery_sales': ['per_item'],
    'machinery_rental': ['per_hour', 'per_day', 'per_acre'],
    'labour': ['per_hour', 'per_day', 'per_acre', 'per_job'],
    'agricultural_services': ['per_hour', 'per_day', 'per_acre', 'per_job'],
  };
  const reasons = [
    'suspected_fraud',
    'misleading_information',
    'abusive_or_inappropriate_content',
    'spam',
    'other',
  ];
  MarketViewModel vmWith(MockClient client) => MarketViewModel(
    MarketRepository(
      ApiClient(
        baseUrl: 'https://example.test',
        token: () => 'fixture',
        client: client,
      ),
    ),
  );
  test('enquiry retries keep their identity and typed details preserve exact crop terms', () async {
    final keys = <String>[];
    final vm = vmWith(
      MockClient((request) async {
        if (request.method == 'POST') {
          final values = jsonDecode(request.body) as Map;
          expect(values['quantity'], '2.000025');
          expect(values['price_pkr'], '5750.25');
          keys.add(values['submission_key'] as String);
          if (keys.length == 1) throw http.ClientException('offline');
          return http.Response('{"data":{"id":15}}', 201);
        }
        return http.Response(
          jsonEncode({
            'data': {
              'id': 15,
              'listing_id': 2,
              'owner_id': 3,
              'title': 'Wheat',
              'status': 'responded',
              'quantity': '2.000025',
              'unit': 'maund',
              'price_pkr': '5750.25',
              'price_basis': 'per_maund',
              'response': 'Tomorrow',
            },
          }),
          200,
        );
      }),
    );
    expect(
      await vm.sendEnquiry(2, '', '2.000025', 'maund', '5750.25', 'per_maund'),
      isFalse,
    );
    expect(
      await vm.sendEnquiry(2, '', '2.000025', 'maund', '5750.25', 'per_maund'),
      isTrue,
    );
    expect(keys.first, keys.last);
    expect(await vm.loadEnquiry(15), isTrue);
    expect(vm.enquiry!.quantity, '2.000025');
    expect(vm.enquiry!.response, 'Tomorrow');
  });
  for (final lang in ['en', 'ur']) {
    testWidgets(
      '$lang report retains its reason and optional explanation on a rejected request',
      (t) async {
        final vm = vmWith(
          MockClient((req) async {
            if (req.url.path.contains('report-targets')) {
              return http.Response('{"data":{"label":"Field equipment"}}', 200);
            }
            if (req.method == 'POST') {
              final body = jsonDecode(req.body) as Map;
              expect(body['reason'], 'misleading_information');
              expect(body['explanation'], '');
              return http.Response('{"errors":{"reason":["Invalid"]}}', 422);
            }
            return http.Response(
              jsonEncode({
                'data': {'billing_units': units, 'report_reasons': reasons},
              }),
              200,
            );
          }),
        );
        await t.pumpWidget(
          ChangeNotifierProvider.value(
            value: vm,
            child: MaterialApp(
              locale: Locale(lang),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const MarketFormScreen.report(type: 'listing', id: 4),
            ),
          ),
        );
        await t.pumpAndSettle();
        final l = AppLocalizations.of(t.element(find.byType(MarketFormScreen)));
        expect(find.text('Field equipment'), findsOneWidget);
        await t.tap(find.byKey(const ValueKey('reason')));
        await t.pumpAndSettle();
        await t.tap(find.text(l.marketMisleading).last);
        await t.pumpAndSettle();
        await t.tap(find.text(l.marketSubmit));
        await t.pumpAndSettle();
        expect(find.text(l.marketInvalid), findsOneWidget);
        expect(find.text(l.marketMisleading), findsOneWidget);
      },
    );
    testWidgets(
      '$lang category changes discard incompatible units and localize valid options',
      (t) async {
        final vm = vmWith(
          MockClient(
            (_) async => http.Response(
              jsonEncode({
                'data': {
                  'billing_units': units,
                  'report_reasons': reasons,
                  'categories': [
                    for (final entry in units.keys.indexed)
                      {
                        'id': entry.$1 + 1,
                        'legacy_key': entry.$2,
                        'family': entry.$2,
                        'name_en': 'Equipment',
                        'name_ur': 'آلات',
                      },
                  ],
                },
              }),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            ),
          ),
        );
        await t.pumpWidget(
          ChangeNotifierProvider.value(
            value: vm,
            child: MaterialApp(
              locale: Locale(lang),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const MarketFormScreen.editor(),
            ),
          ),
        );
        await t.pumpAndSettle();
        final context = t.element(find.byType(MarketFormScreen));
        final l = AppLocalizations.of(context);
        expect(
          Directionality.of(context),
          lang == 'ur' ? TextDirection.rtl : TextDirection.ltr,
        );
        final category = find.byKey(const ValueKey('category'));
        await t.tap(category);
        await t.pumpAndSettle();
        await t.tap(find.text(l.machinerySales).last);
        await t.pumpAndSettle();
        final billing = find.byKey(
          const ValueKey('billing_unit-machinery_sales'),
        );
        await t.tap(billing);
        await t.pumpAndSettle();
        expect(find.text(l.marketHour), findsNothing);
        await t.tap(find.text(l.marketItem).last);
        await t.pumpAndSettle();
        expect(vm.unit, 'per_item');
        await t.tap(category);
        await t.pumpAndSettle();
        await t.tap(find.text(l.machineryRental).last);
        await t.pumpAndSettle();
        expect(vm.unit, isNull);
        expect(find.text(l.marketItem), findsNothing);
        vm.chooseUnit('per_day');
        vm.chooseCategory('labour');
        expect(vm.unit, 'per_day');
        for (final code in [...reasons, ...units.values.expand((u) => u)]) {
          expect(marketLabel(l, code), isNot(code));
        }
      },
    );
  }
  test('a timed-out report keeps its submission key and a changed report gets a fresh key', () async {
    final keys = <String>[];
    final vm = vmWith(
      MockClient((req) async {
        keys.add((jsonDecode(req.body) as Map)['submission_key'] as String);
        if (keys.length == 1) throw http.ClientException('offline');
        return http.Response('{"data":{"id":1}}', 200);
      }),
    );
    expect(await vm.report('offer', 1, 'spam', ''), isFalse);
    expect(await vm.report('offer', 1, 'spam', ''), isTrue);
    expect(await vm.report('offer', 1, 'other', 'New information'), isTrue);
    expect(keys[0], keys[1]);
    expect(keys[2], isNot(keys[1]));
  });
}
