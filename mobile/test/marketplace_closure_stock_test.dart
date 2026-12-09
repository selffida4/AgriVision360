import 'dart:convert';

import 'package:agrivision360/app/session_controller.dart';
import 'package:agrivision360/core/auth/token_storage.dart';
import 'package:agrivision360/core/network/api_client.dart';
import 'package:agrivision360/features/auth/data/auth_repository.dart';
import 'package:agrivision360/features/auth/models/account.dart';
import 'package:agrivision360/features/marketplace/data/market_repository.dart';
import 'package:agrivision360/features/marketplace/presentation/enquiry_screen.dart';
import 'package:agrivision360/features/marketplace/presentation/listing_detail.dart';
import 'package:agrivision360/features/marketplace/presentation/market_view_model.dart';
import 'package:agrivision360/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

void main() {
  Future<AppLocalizations> mount(
    WidgetTester t,
    String lang,
    Widget child,
    MockClient client,
  ) async {
    final api = ApiClient(
      baseUrl: 'https://example.test',
      token: () => 'fixture',
      client: client,
    );
    final session = SessionController(AuthRepository(api), TokenStorage())
      ..account = Account(
        id: 2,
        name: 'QA',
        phone: '',
        email: null,
        role: AccountRole.provider,
        area: '',
        language: lang,
        visibility: 'hidden',
        categories: [],
        mustChangePassword: false,
      );
    await t.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: session),
          ChangeNotifierProvider(
            create: (_) => MarketViewModel(MarketRepository(api)),
          ),
        ],
        child: MaterialApp(
          locale: Locale(lang),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: child,
        ),
      ),
    );
    await t.pumpAndSettle();
    return AppLocalizations.of(t.element(find.byWidget(child)));
  }

  http.Response ok(Map<String, Object?> r) =>
      http.Response(jsonEncode({'data': r}), 200);
  for (final lang in ['en', 'ur']) {
    testWidgets(
      '$lang enquiry closure requires confirmation and preserves both messages',
      (t) async {
        var closes = 0;
        final data = {
          'id': 1,
          'listing_id': 3,
          'owner_id': 5,
          'title': 'QA crop',
          'status': 'responded',
          'message': 'Available?',
          'response': 'Yes',
        };
        final l = await mount(
          t,
          lang,
          const EnquiryScreen(enquiry: 1),
          MockClient((r) async {
            if (r.method == 'POST') {
              closes++;
              expect(jsonDecode(r.body), {'confirmed': true});
              return ok({
                ...data,
                'status': 'closed',
                'closed_by': 2,
                'closed_at': '2026-12-09 09:15:00',
              });
            }
            return ok(data);
          }),
        );
        final close = find.text(l.closeEnquiry);
        await t.ensureVisible(close);
        await t.tap(close);
        await t.pumpAndSettle();
        expect(closes, 0);
        await t.tap(find.text(l.farmCancel));
        await t.pumpAndSettle();
        expect(closes, 0);
        await t.tap(close);
        await t.pumpAndSettle();
        await t.tap(find.widgetWithText(FilledButton, l.closeEnquiry));
        await t.pumpAndSettle();
        expect(closes, 1);
        expect(find.text('Available?'), findsOneWidget);
        expect(find.text('Yes'), findsOneWidget);
        expect(close, findsNothing);
      },
    );
    testWidgets(
      '$lang zero-stock listing retains advertised quantity and disables new actions',
      (t) async {
        final l = await mount(
          t,
          lang,
          const ListingDetail(3),
          MockClient(
            (_) async => ok({
              'id': 3,
              'user_id': 5,
              'category': 'crop',
              'title': 'QA crop',
              'location': 'North',
              'status': 'unavailable',
              'advertised_quantity': '12.5',
              'quantity_unit': 'maund',
              'remaining_kg': '0.000',
              'can_enquire': false,
              'can_propose': false,
            }),
          ),
        );
        expect(find.text(l.marketUnavailable), findsOneWidget);
        expect(find.textContaining('12.5'), findsOneWidget);
        expect(find.textContaining('0.000'), findsOneWidget);
        for (final label in [l.mkSubmit, l.marketSendEnquiry]) {
          final button = find.widgetWithText(FilledButton, label);
          await t.scrollUntilVisible(button, 120);
          expect(t.widget<FilledButton>(button).onPressed, isNull);
        }
      },
    );
  }
}
