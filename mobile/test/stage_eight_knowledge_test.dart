import 'dart:convert';

import 'package:agrivision360/core/device/article_source.dart';
import 'package:agrivision360/core/network/api_client.dart';
import 'package:agrivision360/features/knowledge/data/knowledge_repository.dart';
import 'package:agrivision360/features/knowledge/presentation/knowledge_screens.dart';
import 'package:agrivision360/features/knowledge/presentation/knowledge_view_model.dart';
import 'package:agrivision360/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('only ordinary source links are interactive', () {
    expect(ArticleSource.isLink('https://example.org/a'), isTrue);
    for (final text in [
      'javascript:example',
      'file:///private',
      'https://user@host/',
      'data:text/plain,test',
      'Paper citation',
    ]) {
      expect(ArticleSource.isLink(text), isFalse);
    }
  });
  for (final code in ['ur', 'en']) {
    testWidgets('Knowledge list and publication withdrawal in $code', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 680);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var withdrawn = false;
      final client = MockClient((request) async {
        if (request.headers['authorization'] != 'Bearer test') {
          return http.Response('{}', 401);
        }
        if (withdrawn) return http.Response('{}', 404);
        final article = {
          'title': 'Rice planting',
          'id': 1,
          'language': 'en',
          'languages': ['en'],
          'review_date': '2026-12-10',
          'topic': 'Seed',
          'crop': 'Rice',
        };
        final data = request.url.path.endsWith('/1')
            ? {
                'languages': ['en'],
                'article': request.url.queryParameters['language'] == 'ur'
                    ? null
                    : {...article, 'body': '# Heading\n- Test', 'source': 'QA'},
              }
            : {
                'items': [article],
                'topics': ['Seed'],
                'crops': ['Rice'],
                'last_page': 1,
              };
        return http.Response.bytes(
          utf8.encode(jsonEncode({'data': data})),
          200,
        );
      });
      final repo = KnowledgeRepository(
        ApiClient(
          baseUrl: 'https://example.org/api/v1',
          client: client,
          token: () => 'test',
        ),
      );
      Future<void> mount(KnowledgeViewModel model) async {
        await tester.pumpWidget(
          MaterialApp(
            locale: Locale(code),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: ChangeNotifierProvider.value(
              value: model,
              child: const Scaffold(body: KnowledgeScreen()),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      final list = KnowledgeViewModel(repo, code, (_) async {})..load();
      await mount(list);
      expect(list.error, isNull);
      expect(list.items, hasLength(1));
      expect(find.text('Rice planting'), findsOneWidget);
      final reader = KnowledgeViewModel(repo, code, (_) async {}, id: 1)
        ..load();
      await mount(reader);
      if (code == 'ur') {
        expect(reader.reading?.article, isNull);
        await tester.tap(find.text('English'));
        await tester.pumpAndSettle();
      }
      expect(reader.reading?.article?.source, 'QA');
      withdrawn = true;
      await reader.load();
      await tester.pumpAndSettle();
      expect(reader.reading, isNull);
      expect(reader.error?.status, 404);
      expect(find.text('Rice planting'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
