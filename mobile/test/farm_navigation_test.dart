import 'dart:convert';

import 'package:agrivision360/app/app.dart';
import 'package:agrivision360/app/session_controller.dart';
import 'package:agrivision360/core/network/api_client.dart';
import 'package:agrivision360/features/auth/data/auth_repository.dart';
import 'package:agrivision360/features/farms/data/farms_repository.dart';
import 'package:agrivision360/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'stage_one_session_test.dart' show MemoryTokens, account;

void main() {
  for (final language in ['en', 'ur']) {
    testWidgets(
      '$language farm and field details, delete confirmation and cancellation',
      (tester) async {
        final tokens = MemoryTokens()..saved = 'test-token';
        var deletions = 0;
        final field = {
          'id': 9,
          'farm_id': 7,
          'name': 'North Plot',
          'location': 'Vehari',
          'area': '1.250000',
          'area_unit': 'kanal',
          'archived': false,
          'cycles_count': 0,
          'cycles': [],
        };
        final farm = {
          'id': 7,
          'name': 'Chak 45',
          'location': 'Vehari',
          'fields_count': 1,
          'archived': false,
          'fields': [field],
        };
        final api = ApiClient(
          baseUrl: 'https://example.test/api/v1',
          token: () => tokens.token,
          client: MockClient((req) async {
            final path = req.url.path;
            Object? data;
            if (path.contains('/dashboard/')) {
              data = <String, dynamic>{};
            } else if (path.endsWith('/me')) {
              data = account(language: language);
            } else if (req.method == 'DELETE') {
              deletions++;
              expect(jsonDecode(req.body)['fields_count'], 1);
            } else if (path.endsWith('/fields/9')) {
              data = field;
            } else if (path.endsWith('/farms/7')) {
              data = farm;
            } else if (path.endsWith('/farms')) {
              return http.Response(
                jsonEncode({
                  'data': deletions == 0 ? [farm] : [],
                  'meta': {'current_page': 1, 'last_page': 1},
                }),
                200,
              );
            } else {
              fail('Unexpected route $path');
            }
            return http.Response(jsonEncode({'data': data}), 200);
          }),
        );
        final auth = AuthRepository(api);
        final session = SessionController(auth, tokens);
        await session.restore();
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              Provider.value(value: api),
              Provider.value(value: auth),
              Provider.value(value: FarmsRepository(api)),
              ChangeNotifierProvider.value(value: session),
            ],
            child: const AgriVisionApp(),
          ),
        );
        await tester.pumpAndSettle();
        final l = AppLocalizations.of(
          tester.element(find.byType(Scaffold).first),
        );
        await tester.tap(find.byIcon(Icons.menu));
        await tester.pumpAndSettle();
        await tester.tap(find.text(l.myFarm));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Chak 45'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('North Plot'));
        await tester.pumpAndSettle();
        expect(find.text(l.emptyHistory), findsOneWidget);
        expect(find.textContaining(l.kanalUnit), findsOneWidget);
        GoRouter.of(tester.element(find.text(l.emptyHistory))).pop();
        await tester.pumpAndSettle();
        final button = find.text(l.farmDelete);
        await tester.ensureVisible(button);
        await tester.tap(button);
        await tester.pumpAndSettle();
        expect(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.text('Chak 45'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.text('${l.farmCount} · 1'),
          ),
          findsOneWidget,
        );
        expect(find.text(l.farmDeleteWarning), findsOneWidget);
        await tester.tap(find.text(l.farmCancel));
        await tester.pumpAndSettle();
        expect(deletions, 0);
        await tester.tap(button);
        await tester.pumpAndSettle();
        await tester.tap(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.widgetWithText(FilledButton, l.farmDelete),
          ),
        );
        await tester.pumpAndSettle();
        expect(deletions, 1);
        expect(find.text(l.emptyFarms), findsOneWidget);
      },
    );
  }
}
