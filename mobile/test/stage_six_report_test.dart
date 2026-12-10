import 'dart:convert';

import 'package:agrivision360/core/network/api_client.dart';
import 'package:agrivision360/features/reports/data/report_repository.dart';
import 'package:agrivision360/features/reports/data/report_print.dart';
import 'package:agrivision360/features/reports/presentation/report_screen.dart';
import 'package:agrivision360/features/reports/presentation/report_view_model.dart';
import 'package:agrivision360/l10n/app_localizations.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

void main() {
  for (final language in ['en', 'ur']) {
    testWidgets('$language uses the same figures in report and print handoff', (
      t,
    ) async {
      final record = {
        'id': 2,
        'crop': 'Review <grain>',
        'status': 'harvested',
        'final': false,
        'sale_count': 1,
        'harvest_count': 1,
        'revenue_pkr': '180000.00',
        'sale_net_pkr': '172000.00',
        'allocated_selling_pkr': '8000.00',
        'result_pkr': '60000.00',
        'unsold_kg': '800.000',
        'budget': {
          'planned_pkr': '200000.00',
          'spent_pkr': '120000.00',
          'remaining_pkr': '80000.00',
          'overrun_pkr': '0.00',
          'utilization_pct': '60.00',
          'actual_count': 3,
          'phases': {
            'cultivation': '100000.00',
            'harvest_post_harvest': '12000.00',
            'selling': '8000.00',
          },
        },
        'stock': {
          'harvested_kg': '4000.000',
          'sold_kg': '3200.000',
          'remaining_kg': '800.000',
          'loss_kg': '0.000',
          'reserved_kg': '0.000',
        },
        'incomplete_sales': [],
        'shared': [],
      };
      final client = ApiClient(
        baseUrl: 'https://review.test',
        token: () => 'test',
        client: MockClient(
          (r) async => http.Response(
            jsonEncode({
              'data': r.url.path.endsWith('/crops')
                  ? [
                      {
                        'id': 2,
                        'farm': 'North',
                        'field': 'East',
                        'crop': 'Review <grain>',
                        'season': 'Rabi',
                      },
                    ]
                  : record,
            }),
            200,
          ),
        ),
      );
      await t.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => ReportViewModel(ReportRepository(client)),
          child: MaterialApp(
            locale: Locale(language),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const ReportScreen(2),
          ),
        ),
      );
      await t.pumpAndSettle();
      final l = AppLocalizations.of(t.element(find.byType(ReportScreen)));
      expect(find.text(l.cropResultToDate), findsOneWidget);
      expect(find.text(l.finalCropProfit), findsNothing);
      await t.scrollUntilVisible(find.text(l.reportPrintPreview), 350);
      await t.tap(find.text(l.reportPrintPreview));
      await t.pumpAndSettle();
      expect(find.byType(ReportPreview), findsOneWidget);
      String? html;
      const channel = MethodChannel('agrivision360/reports');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (c) async {
        html = c.arguments['html'];
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      await t.scrollUntilVisible(find.text(l.printSave), 350);
      await t.tap(find.text(l.printSave));
      await t.pumpAndSettle();
      expect(html, contains('Review &lt;grain&gt;'));
      expect(html, contains('60,000.00'));
      expect(html, contains('800.000'));
      expect(html, contains(language == 'ur' ? 'dir="rtl"' : 'dir="ltr"'));
      expect(find.text(l.printDialogOpened), findsOneWidget);
    });
  }
}
