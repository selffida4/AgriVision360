import 'dart:convert';

import 'package:agrivision360/core/network/api_client.dart';
import 'package:agrivision360/features/sales/data/sale_repository.dart';
import 'package:agrivision360/features/sales/presentation/sale_view_model.dart';
import 'package:agrivision360/features/sales/presentation/sale_screens.dart';
import 'package:agrivision360/features/home/data/dashboard_repository.dart';
import 'package:agrivision360/features/home/presentation/dashboard_view_model.dart';
import 'package:agrivision360/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

void main() {
  ApiClient api(MockClient client) => ApiClient(
    baseUrl: 'https://review.test',
    token: () => 'test',
    client: client,
  );
  final sale = {
    'id': 5,
    'buyer': 'Mill',
    'sale_date': '2026-12-10',
    'quantity': '40',
    'unit': 'maund',
    'price_pkr': '3000.00',
    'price_basis': 'per_maund',
    'gross_pkr': '120000.00',
    'net_pkr': '111000.00',
    'allocated_pkr': '9000.00',
    'costs_complete': false,
    'crop_cycle_id': 2,
    'offer_id': null,
    'batches': [
      {'harvest_id': 4, 'quantity': '25', 'unit': 'maund'},
      {'harvest_id': 7, 'quantity': '15', 'unit': 'maund'},
    ],
    'costs': [],
  };
  test('an unconfirmed sale retries the exact original body, allocation rows and key', () async {
    final requests = <String>[], keys = <String>[];
    final vm = SaleViewModel(
      SaleRepository(
        api(
          MockClient((r) async {
            requests.add(r.body);
            keys.add(r.headers['Idempotency-Key']!);
            if (keys.length == 1) throw http.ClientException('offline');
            return http.Response(jsonEncode({'data': sale}), 200);
          }),
        ),
      ),
    );
    final batches = <BatchLine>[
      (id: 4, quantity: '25', unit: 'maund'),
      (id: 7, quantity: '15', unit: 'maund'),
    ];
    final SaleDraft draft = (
      buyer: 'Mill',
      date: '2026-12-10',
      quantity: '40',
      unit: 'maund',
      price: '3000.00',
      basis: 'per_maund',
      offer: 2,
      listing: null,
      complete: false,
      batches: batches,
      costs: [(id: 3, amount: '9000.00')],
    );
    expect(await vm.record(2, draft), isFalse);
    expect(vm.detail, isNull);
    expect(vm.unknown, isTrue);
    batches.clear();
    expect(await vm.record(2, draft), isTrue);
    expect(keys[1], keys[0]);
    expect(requests[1], requests[0]);
    expect(vm.unknown, isFalse);
    expect(vm.detail!.batches.length, 2);
  });
  test('dashboard section failures do not discard another section or coerce missing budgets to zero', () async {
    final vm = DashboardViewModel(
      DashboardRepository(
        api(
          MockClient((r) async {
            if (r.url.path.endsWith('/stock')) {
              throw http.ClientException('offline');
            }
            return http.Response(
              '{"data":{"planned_pkr":null,"actual_pkr":"401.10","estimated_pkr":"37.00","missing_plans":1}}',
              200,
            );
          }),
        ),
      ),
    );
    await Future.wait([vm.load('stock'), vm.load('budget')]);
    expect(vm.errors.containsKey('stock'), isTrue);
    expect(vm.data['budget']!.first.value, isNull);
    expect(vm.data['budget']![1].value, '401.10');
  });
  for (final lang in ['en', 'ur']) {
    testWidgets(
      '$lang M28 keeps the entered buyer and exposes required fields before confirming',
      (t) async {
        final vm = SaleViewModel(
          SaleRepository(
            api(
              MockClient((r) async {
                if (r.method != 'GET') fail('Invalid sale was submitted');
                final body = r.url.path.endsWith('/options')
                    ? {
                        'data': {
                          'crop': 'Local rice',
                          'editable': true,
                          'batches': [
                            {'id': 9, 'remaining_kg': '51.101'},
                          ],
                          'listings': [],
                          'offers': [],
                          'costs': [],
                        },
                      }
                    : {'data': [], 'page': 1, 'last': 1};
                return http.Response(jsonEncode(body), 200);
              }),
            ),
          ),
        );
        await t.pumpWidget(
          ChangeNotifierProvider.value(
            value: vm,
            child: MaterialApp(
              locale: Locale(lang),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              home: const SaleScreen(cycle: 2, create: true),
            ),
          ),
        );
        await t.pumpAndSettle();
        final l = AppLocalizations.of(t.element(find.byType(SaleScreen)));
        await t.enterText(find.byKey(const ValueKey('buyer')), 'Market stall');
        await t.ensureVisible(find.text(l.addBatch));
        await t.tap(find.text(l.addBatch));
        await t.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('batches.1.harvest_id')),
          findsOneWidget,
        );
        await t.ensureVisible(find.text(l.confirmSale));
        await t.tap(find.text(l.confirmSale));
        await t.pumpAndSettle();
        expect(find.text(l.requiredField), findsWidgets);
        expect(find.text('Market stall'), findsOneWidget);
        expect(vm.detail, isNull);
      },
    );
    Future<AppLocalizations> show(
      WidgetTester t,
      Widget child,
      MockClient client,
    ) async {
      await t.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => SaleViewModel(SaleRepository(api(client))),
          child: MaterialApp(
            locale: Locale(lang),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: child,
          ),
        ),
      );
      await t.pumpAndSettle();
      return AppLocalizations.of(t.element(find.byType(SaleScreen)));
    }

    testWidgets(
      '$lang M29 distinguishes unresolved estimates from confirmed costs',
      (t) async {
        var blocked = true, confirms = 0;
        final base = {
          ...sale,
          'version': 3,
          'editable': true,
          'identified_expenses': [
            {
              'id': 4,
              'category': 'transport',
              'status': 'estimated',
              'resolved': false,
            },
          ],
          'missing_costs': 'Awaiting invoice',
        };
        final client = MockClient((req) async {
          if (req.method == 'POST') {
            confirms++;
            expect(jsonDecode(req.body), {'version': 3, 'confirmed': true});
          }
          return http.Response(
            jsonEncode({
              'data': {
                ...base,
                if (!blocked) ...{
                  'missing_costs': null,
                  'identified_expenses': [],
                },
                if (confirms == 1) ...{
                  'costs_complete': true,
                  'costs_confirmed_at': '2026-12-10 12:30:00',
                  'version': 4,
                },
              },
            }),
            200,
          );
        });
        final l = await show(t, const SaleScreen(sale: 5), client);
        final confirm = find.widgetWithText(FilledButton, l.confirmSaleCosts);
        await t.ensureVisible(confirm);
        expect(t.widget<FilledButton>(confirm).onPressed, isNull);
        expect(find.textContaining('Awaiting invoice'), findsOneWidget);
        blocked = false;
        await t.pumpWidget(const SizedBox.shrink());
        await show(t, const SaleScreen(sale: 5), client);
        await t.ensureVisible(confirm);
        await t.tap(confirm);
        await t.pumpAndSettle();
        expect(confirms, 0);
        await t.tap(find.text(l.mkConfirm));
        await t.pumpAndSettle();
        expect(confirms, 1);
        expect(find.textContaining('2026-12-10 12:30:00'), findsOneWidget);
      },
    );
    testWidgets(
      '$lang correction retains entered reason and maps rejected allocation',
      (t) async {
        final client = MockClient((req) async {
          if (req.method == 'PUT') {
            final v = jsonDecode(req.body) as Map;
            expect(v['reason'], 'Scale ticket');
            expect(v['version'], 7);
            expect(v.containsKey('offer_id'), isFalse);
            return http.Response(
              '{"errors":{"batches.1.quantity":["Over limit"]}}',
              422,
            );
          }
          if (req.url.path.endsWith('/options')) {
            return http.Response(
              jsonEncode({
                'data': {
                  'crop': 'Wheat',
                  'editable': true,
                  'batches': [
                    for (final id in [4, 7])
                      {
                        'id': id,
                        'remaining_kg': '0.000',
                        'allocation_limit_kg': '1500.000',
                      },
                  ],
                  'offers': [],
                  'listings': [],
                  'costs': [],
                },
              }),
              200,
            );
          }
          if (req.url.path.endsWith('/sales')) {
            return http.Response('{"data":[],"last":1}', 200);
          }
          return http.Response(
            jsonEncode({
              'data': {...sale, 'editable': true, 'version': 7},
            }),
            200,
          );
        });
        final l = await show(
          t,
          const SaleScreen(sale: 5, correcting: true),
          client,
        );
        await t.enterText(find.byKey(const ValueKey('reason')), 'Scale ticket');
        final save = find.widgetWithText(FilledButton, l.correctSale);
        await t.ensureVisible(save);
        await t.tap(save);
        await t.pumpAndSettle();
        await t.tap(find.text(l.mkConfirm));
        await t.pumpAndSettle();
        expect(find.text(l.marketInvalid), findsOneWidget);
        expect(find.text('Scale ticket'), findsOneWidget);
      },
    );
    testWidgets('$lang M29 shows actual basis and incomplete cost disclosure', (
      t,
    ) async {
      final l = await show(
        t,
        const SaleScreen(sale: 5),
        MockClient((_) async => http.Response(jsonEncode({'data': sale}), 200)),
      );
      expect(find.text(l.saleNet), findsOneWidget);
      expect(find.textContaining('111,000.00'), findsOneWidget);
      expect(find.text(l.costIncomplete), findsOneWidget);
    });
    testWidgets(
      '$lang M32 highlights the exact submitted row and keeps its draft',
      (t) async {
        final data = {
          'id': 1,
          'version': 2,
          'category': 'transport',
          'status': 'actual',
          'original_pkr': '15000.00',
          'crop_cap_pkr': '9000.00',
          'available_pkr': '8000.00',
          'allocated_pkr': '1000.00',
          'unallocated_crop_pkr': '2000.00',
          'sales': [
            {'id': 11, 'buyer': 'First', 'allocated_pkr': null},
            {'id': 28, 'buyer': 'Second', 'allocated_pkr': '1000.00'},
          ],
        };
        final l = await show(
          t,
          const SaleScreen(cycle: 2, expense: 1),
          MockClient((r) async {
            if (r.method == 'PUT') {
              expect(
                (jsonDecode(r.body)['rows'] as List).single['sale_id'],
                28,
              );
              return http.Response(
                '{"errors":{"rows.0.amount_pkr":["Over cap"]}}',
                422,
              );
            }
            return http.Response(jsonEncode({'data': data}), 200);
          }),
        );
        final field = find.byKey(const ValueKey('rows.28.amount_pkr'));
        await t.ensureVisible(field);
        await t.enterText(field, '9900.00');
        await t.ensureVisible(find.text(l.save));
        await t.tap(find.text(l.save));
        await t.pumpAndSettle();
        expect(find.text(l.marketInvalid), findsOneWidget);
        expect(find.text('9900.00'), findsOneWidget);
      },
    );
  }
}
