import 'dart:convert';

import 'package:agrivision360/core/network/api_client.dart';
import 'package:agrivision360/features/sales/data/comparison_repository.dart';
import 'package:agrivision360/features/sales/presentation/comparison_screen.dart';
import 'package:agrivision360/features/sales/presentation/comparison_view_model.dart';
import 'package:agrivision360/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

void main() {
  for (final lang in ['en', 'ur']) {
    testWidgets(
      '$lang preserves source quantities and separates incomplete results',
      (t) async {
        final row = {
          'id': 7,
          'source': 'in_app',
          'quantity': '2',
          'unit': 'maund',
          'price_pkr': '3000.00',
          'price_basis': 'per_maund',
          'gross_pkr': '6000.00',
          'known_cost_pkr': '15.30',
          'net_pkr': '5984.70',
          'net_per_maund_pkr': '2992.35',
          'maximum_pkr': null,
          'rank': 1,
          'tied': false,
          'costs': {'transport': '15.30'},
        };
        final api = ApiClient(
          baseUrl: 'https://qa.test',
          token: () => 'fixture',
          client: MockClient(
            (req) async => http.Response(
              jsonEncode({
                'data': {
                  'title': 'Millet',
                  'eligible_ids': [7, 8],
                  'complete': [row],
                  'incomplete': [
                    {
                      ...row,
                      'id': 8,
                      'rank': null,
                      'source': 'manual',
                      'net_pkr': null,
                      'net_per_maund_pkr': null,
                      'maximum_pkr': '6000.00',
                      'could_match_or_lead': true,
                      'costs': {'transport': null},
                    },
                  ],
                },
              }),
              200,
            ),
          ),
        );
        await t.pumpWidget(
          ChangeNotifierProvider(
            create: (_) => ComparisonViewModel(ComparisonRepository(api), 11),
            child: MaterialApp(
              locale: Locale(lang),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const ComparisonScreen(),
            ),
          ),
        );
        await t.pumpAndSettle();
        final l = AppLocalizations.of(t.element(find.byType(ComparisonScreen)));
        expect(find.text(l.highestEstimate), findsOneWidget);
        expect(find.textContaining('5,984.70'), findsWidgets);
        await t.scrollUntilVisible(find.text(l.maximumEstimate), 180);
        expect(find.text(l.incompleteEstimates), findsOneWidget);
        expect(t.takeException(), isNull);
      },
    );
  }
}
