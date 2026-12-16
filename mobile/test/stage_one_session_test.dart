import 'dart:convert';

import 'package:agrivision360/app/app.dart';
import 'package:agrivision360/app/session_controller.dart';
import 'package:agrivision360/core/auth/token_storage.dart';
import 'package:agrivision360/core/network/api_client.dart';
import 'package:agrivision360/features/auth/data/auth_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

ApiClient emptyDashboard() => ApiClient(
  baseUrl: 'https://example.test/api/v1',
  token: () => 'test-token',
  client: MockClient(
    (request) async => request.url.path.startsWith('/api/v1/dashboard/')
        ? http.Response('{"data":{}}', 200)
        : http.Response('{}', 404),
  ),
);

class MemoryTokens extends TokenStorage {
  String? saved;
  @override
  String? get token => saved;
  @override
  bool get hasToken => saved != null;
  @override
  Future<void> load() async {}
  @override
  Future<void> save(String token) async => saved = token;
  @override
  Future<void> clear() async => saved = null;
}

Map<String, Object?> account({
  String role = 'farmer',
  String language = 'en',
}) => {
  'id': 1,
  'name': 'Test user',
  'phone': '+923001000001',
  'email': null,
  'role': role,
  'district_or_service_area': 'Vehari',
  'preferred_language': language,
  'contact_visibility': 'hidden',
  'service_categories': <String>[],
  'must_change_password': false,
};

void main() {
  test('session restore retains a saved token on network failure and clears HTTP 401', () async {
    final tokens = MemoryTokens()..saved = 'test-token';
    var networkDown = true;
    final repository = AuthRepository(
      ApiClient(
        baseUrl: 'https://example.test/api/v1',
        client: MockClient((request) async {
          expect(request.headers['Authorization'], 'Bearer test-token');
          if (networkDown) throw http.ClientException('Network unavailable');
          return http.Response('{"message":"Unauthenticated."}', 401);
        }),
        token: () => tokens.token,
      ),
    );
    final session = SessionController(repository, tokens);
    await session.restore();
    expect(session.status, SessionStatus.offline);
    expect(tokens.saved, 'test-token');

    networkDown = false;
    await session.restore();
    expect(session.status, SessionStatus.signedOut);
    expect(tokens.saved, isNull);
  });

  testWidgets(
    'confirmed provider session restores in Urdu with role navigation',
    (tester) async {
      final tokens = MemoryTokens()..saved = 'test-token';
      final repository = AuthRepository(
        ApiClient(
          baseUrl: 'https://example.test/api/v1',
          client: MockClient((request) async {
            expect(request.url.path, '/api/v1/me');
            return http.Response(
              jsonEncode({
                'data': account(role: 'service_provider', language: 'ur'),
              }),
              200,
            );
          }),
          token: () => tokens.token,
        ),
      );
      final session = SessionController(repository, tokens);
      await session.restore();
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<ApiClient>.value(value: emptyDashboard()),
            Provider<AuthRepository>.value(value: repository),
            ChangeNotifierProvider<SessionController>.value(value: session),
          ],
          child: const AgriVisionApp(),
        ),
      );
      await tester.pumpAndSettle();
      final title = find.text('خدمت فراہم کنندہ کا ڈیش بورڈ');
      expect(title, findsOneWidget);
      expect(Directionality.of(tester.element(title)), TextDirection.rtl);
      await tester.tap(find.byIcon(Icons.menu));
      await tester.pumpAndSettle();
      expect(find.text('میرا کھیت'), findsNothing);
      expect(find.text('پروفائل'), findsOneWidget);
    },
  );

  testWidgets('farmer signs in, reaches My Farm and signs out', (tester) async {
    final tokens = MemoryTokens();
    final repository = AuthRepository(
      ApiClient(
        baseUrl: 'https://example.test/api/v1',
        client: MockClient((request) async {
          if (request.url.path == '/api/v1/auth/logout') {
            expect(request.headers['Authorization'], 'Bearer test-token');
            return http.Response('{"data":null}', 200);
          }
          expect(request.url.path, '/api/v1/auth/login');
          expect(jsonDecode(request.body)['identifier'], '03001000001');
          return http.Response(
            jsonEncode({
              'data': {'user': account(), 'token': 'test-token'},
            }),
            200,
          );
        }),
        token: () => tokens.token,
      ),
    );
    final session = SessionController(repository, tokens);
    await session.restore();
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<ApiClient>.value(value: emptyDashboard()),
          Provider<AuthRepository>.value(value: repository),
          ChangeNotifierProvider<SessionController>.value(value: session),
        ],
        child: const AgriVisionApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, '03001000001');
    await tester.enterText(find.byType(TextFormField).last, 'test-password');
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Farmer dashboard'), findsOneWidget);
    expect(tokens.saved, 'test-token');
    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    expect(find.text('My Farm'), findsOneWidget);
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    final signOut = find.widgetWithText(TextButton, 'Sign out');
    await tester.scrollUntilVisible(
      signOut,
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(signOut);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(FilledButton, 'Sign in'), findsOneWidget);
    expect(tokens.saved, isNull);
  });

  testWidgets('temporary password blocks the dashboard after session restore', (
    tester,
  ) async {
    final tokens = MemoryTokens()..saved = 'temporary-session';
    final repository = AuthRepository(
      ApiClient(
        baseUrl: 'https://example.test/api/v1',
        client: MockClient((request) async {
          expect(request.url.path, '/api/v1/me');
          return http.Response(
            jsonEncode({
              'data': {...account(), 'must_change_password': true},
            }),
            200,
          );
        }),
        token: () => tokens.token,
      ),
    );
    final session = SessionController(repository, tokens);
    await session.restore();
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<ApiClient>.value(value: emptyDashboard()),
          Provider<AuthRepository>.value(value: repository),
          ChangeNotifierProvider<SessionController>.value(value: session),
        ],
        child: const AgriVisionApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('Replace your temporary password before continuing.'),
      findsOneWidget,
    );
    expect(find.text('Farmer dashboard'), findsNothing);
  });

  testWidgets('registration submits the role profile and returns to Login', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(800, 1200);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final tokens = MemoryTokens();
    final repository = AuthRepository(
      ApiClient(
        baseUrl: 'https://example.test/api/v1',
        client: MockClient((request) async {
          expect(request.url.path, '/api/v1/auth/register');
          final payload = jsonDecode(request.body) as Map<String, Object?>;
          expect(payload['role'], 'farmer');
          expect(payload['phone'], '03001000001');
          expect(payload['email'], isNull);
          expect(payload['district_or_service_area'], 'Vehari');
          return http.Response(jsonEncode({'data': account()}), 201);
        }),
        token: () => tokens.token,
      ),
    );
    final session = SessionController(repository, tokens);
    await session.restore();
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<ApiClient>.value(value: emptyDashboard()),
          Provider<AuthRepository>.value(value: repository),
          ChangeNotifierProvider<SessionController>.value(value: session),
        ],
        child: const AgriVisionApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(OutlinedButton, 'Create account'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Test Farmer');
    await tester.enterText(fields.at(1), '03001000001');
    await tester.enterText(fields.at(3), 'Vehari');
    await tester.enterText(fields.at(4), 'test-password');
    await tester.enterText(fields.at(5), 'test-password');
    await tester.tap(find.widgetWithText(FilledButton, 'Create account'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(FilledButton, 'Sign in'), findsOneWidget);
    expect(tokens.saved, isNull);
  });
}
