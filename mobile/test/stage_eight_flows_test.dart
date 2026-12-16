import 'dart:convert';

import 'package:agrivision360/app/app.dart';
import 'package:agrivision360/app/session_controller.dart';
import 'package:agrivision360/core/network/api_client.dart';
import 'package:agrivision360/features/auth/data/auth_repository.dart';
import 'package:agrivision360/features/home/presentation/home_screen.dart';
import 'package:agrivision360/features/knowledge/presentation/knowledge_screens.dart';
import 'package:agrivision360/features/marketplace/presentation/market_screens.dart';
import 'package:agrivision360/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'stage_one_session_test.dart' show MemoryTokens, account;

void roleFlows() {
  for (final role in ['farmer', 'service_provider']) {
    for (final language in ['en', 'ur']) {
      testWidgets(
        'Login, role dashboard, discovery, Knowledge and logout $role $language',
        (t) async {
          final storage = MemoryTokens();
          final requests = <String>[];
          final api = ApiClient(
            baseUrl: 'https://qa.example.test/api/v1',
            token: () => storage.token,
            client: MockClient((req) async {
              final path = req.url.path.substring('/api/v1/'.length);
              requests.add(path);
              if (path != 'auth/login' &&
                  req.headers['authorization'] != 'Bearer isolated') {
                return http.Response('{}', 401);
              }
              final article = {
                'id': 21,
                'title': 'QA article',
                'review_date': '2026-12-08',
                'language': language,
                'languages': [language],
                'crop': 'QA crop',
                'topic': 'QA topic',
              };
              final Object data = switch (path) {
                'auth/login' => {
                  'token': 'isolated',
                  'user': account(role: role, language: language),
                },
                'marketplace/options' => {
                  'categories': [],
                  'billing_units': {},
                  'report_reasons': [],
                },
                'marketplace/listings' => [],
                'dashboard/budget' => {
                  'planned_pkr': '1200.40',
                  'actual_pkr': '755.05',
                },
                'knowledge/articles' => {
                  'items': [article],
                  'topics': [],
                  'crops': [],
                  'last_page': 1,
                },
                'knowledge/articles/21' => {
                  'article': {
                    ...article,
                    'body': 'QA content',
                    'source': 'QA test fixture',
                  },
                  'languages': [language],
                },
                _ => <String, Object?>{},
              };
              return http.Response(
                jsonEncode({'data': data, 'current_page': 1, 'last_page': 1}),
                200,
              );
            }),
          );
          final auth = AuthRepository(api);
          final session = SessionController(auth, storage);
          await session.restore();
          await t.pumpWidget(
            MultiProvider(
              providers: [
                Provider.value(value: auth),
                Provider.value(value: api),
                ChangeNotifierProvider.value(value: session),
              ],
              child: const AgriVisionApp(),
            ),
          );
          await t.pumpAndSettle();
          await t.enterText(find.byType(TextFormField).first, '03001000001');
          await t.enterText(find.byType(TextFormField).last, 'fixture-only');
          final login = find.widgetWithText(FilledButton, 'Sign in');
          await t.ensureVisible(login);
          await t.tap(login);
          await t.pumpAndSettle();
          final context = t.element(find.byType(HomeScreen));
          final l = AppLocalizations.of(context);
          expect(
            Directionality.of(context),
            language == 'ur' ? TextDirection.rtl : TextDirection.ltr,
          );
          expect(session.account!.role.value, role);
          expect(requests.contains('dashboard/budget'), role == 'farmer');
          if (role == 'farmer') {
            expect(find.textContaining('755.05'), findsOneWidget);
          }
          Future<void> open(String name) async {
            await t.tap(find.byIcon(Icons.menu));
            await t.pumpAndSettle();
            final entry = find.text(name).last;
            await t.ensureVisible(entry);
            await t.tap(entry);
            await t.pumpAndSettle();
          }

          await open(l.marketplace);
          expect(find.byType(MarketIndexScreen), findsOneWidget);
          expect(requests, contains('marketplace/listings'));
          await open(l.knowledge);
          expect(find.byType(KnowledgeScreen), findsOneWidget);
          final title = find.text('QA article');
          await t.ensureVisible(title);
          await t.tap(title);
          await t.pumpAndSettle();
          expect(find.textContaining('QA content'), findsOneWidget);
          await t.binding.handlePopRoute();
          await t.pumpAndSettle();
          expect(
            requests.where((p) => p == 'knowledge/articles'),
            hasLength(2),
          );
          await session.signOut();
          await t.pumpAndSettle();
          expect(storage.saved, isNull);
          expect(find.byType(TextFormField), findsNWidgets(2));
          expect(t.takeException(), isNull);
        },
      );
    }
  }
}

void main() => roleFlows();
