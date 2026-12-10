import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:agrivision360/app/session_controller.dart';
import 'package:agrivision360/core/auth/token_storage.dart';
import 'package:agrivision360/core/network/api_client.dart';
import 'package:agrivision360/core/theme/app_theme.dart';
import 'package:agrivision360/core/ui/farm_design.dart';
import 'package:agrivision360/features/auth/data/auth_repository.dart';
import 'package:agrivision360/features/auth/models/account.dart';
import 'package:agrivision360/features/sales/data/comparison_repository.dart';
import 'package:agrivision360/features/sales/presentation/comparison_view_model.dart';
import 'package:agrivision360/features/sales/presentation/comparison_screen.dart';
import 'package:agrivision360/features/sales/data/sale_repository.dart';
import 'package:agrivision360/features/sales/presentation/sale_view_model.dart';
import 'package:agrivision360/features/sales/presentation/sale_screens.dart';
import 'package:agrivision360/features/home/data/dashboard_repository.dart';
import 'package:agrivision360/features/home/presentation/dashboard_view_model.dart';
import 'package:agrivision360/features/home/presentation/home_screen.dart';
import 'package:agrivision360/l10n/app_localizations.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

void main() {
  const font = String.fromEnvironment('REVIEW_FONT');
  if (font.isEmpty) return;
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    for (final e in {
      'ReviewSans': font,
      'MaterialIcons': const String.fromEnvironment('ICON_FONT'),
    }.entries) {
      final loader = FontLoader(e.key)
        ..addFont(
          Future.value(ByteData.sublistView(File(e.value).readAsBytesSync())),
        );
      await loader.load();
    }
  });
  final dir = Directory('../docs/stage-5/verification');
  final fixture = jsonDecode(
    File('${dir.path}/review-data.json').readAsStringSync(),
  ) as Map;
  for (final lang in ['en', 'ur']) {
    for (final screen in [
      'M04',
      'M05',
      'M25',
      'M28',
      'M29',
      'M29-correction',
      'M32',
      'M28-validation',
      'M29-empty',
      'M25-offline',
      'M25-incomplete',
    ]) {
      testWidgets('$lang $screen renders Stage 5 data', (t) async {
        t.view.devicePixelRatio = 1;
        t.view.physicalSize = const Size(390, 844);
        addTearDown(t.view.resetDevicePixelRatio);
        addTearDown(t.view.resetPhysicalSize);
        final provider = screen == 'M05',
            responses = fixture[provider ? 'provider' : 'farmer'] as Map;
        final api = ApiClient(
          baseUrl: 'https://example.test',
          token: () => 'fixture',
          client: MockClient((r) async {
            if (screen.endsWith('offline')) {
              throw http.ClientException('offline');
            }
            final data = responses[r.url.path];
            if (data == null) {
              throw StateError('Missing review route ${r.url.path}');
            }
            return http.Response.bytes(
              utf8.encode(jsonEncode(data)),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }),
        );
        final session = SessionController(AuthRepository(api), TokenStorage())
          ..account = Account(
            id: 1,
            name: 'Review account',
            phone: '',
            email: null,
            role: provider ? AccountRole.provider : AccountRole.farmer,
            area: '',
            language: lang,
            visibility: 'hidden',
            categories: [],
            mustChangePassword: false,
          );
        final cycle = fixture['cycle'] as int;
        final widget = switch (screen) {
          'M04' || 'M05' => const Scaffold(body: HomeScreen()),
          'M25' ||
          'M25-offline' ||
          'M25-incomplete' => const ComparisonScreen(),
          'M29' => SaleScreen(sale: fixture['sale']),
          'M29-correction' => SaleScreen(
            sale: fixture['sale'],
            correcting: true,
          ),
          'M29-empty' => SaleScreen(cycle: cycle),
          'M32' => SaleScreen(cycle: cycle, expense: fixture['expense']),
          _ => SaleScreen(cycle: cycle, create: true),
        };
        final locale = Locale(lang),
            theme = buildAppTheme(locale),
            key = GlobalKey();
        await t.pumpWidget(
          RepaintBoundary(
            key: key,
            child: MultiProvider(
              providers: [
                ChangeNotifierProvider.value(value: session),
                ChangeNotifierProvider(
                  create: (_) => ComparisonViewModel(
                    ComparisonRepository(api),
                    fixture['listing'],
                  ),
                ),
                ChangeNotifierProvider(
                  create: (_) => SaleViewModel(SaleRepository(api)),
                ),
                ChangeNotifierProvider(
                  create: (_) => DashboardViewModel(DashboardRepository(api)),
                ),
              ],
              child: MaterialApp(
                locale: locale,
                debugShowCheckedModeBanner: false,
                supportedLocales: AppLocalizations.supportedLocales,
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                theme: theme.copyWith(
                  textTheme: theme.textTheme.apply(fontFamily: 'ReviewSans'),
                ),
                home: FarmDesign(child: widget),
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        if (screen == 'M28-validation') {
          final l = AppLocalizations.of(t.element(find.byType(SaleScreen)));
          await t.ensureVisible(find.text(l.confirmSale));
          await t.tap(find.text(l.confirmSale));
          await t.pumpAndSettle();
          await t.ensureVisible(find.byKey(const ValueKey('buyer')));
          await t.pumpAndSettle();
          expect(find.text(l.requiredField), findsWidgets);
        }
        if (screen == 'M25-incomplete') {
          final l = AppLocalizations.of(
            t.element(find.byType(ComparisonScreen)),
          );
          await t.scrollUntilVisible(find.text(l.maximumEstimate), 240);
          await t.ensureVisible(find.text(l.missingCouldLead));
          await t.pumpAndSettle();
        }
        expect(t.takeException(), isNull);
        final boundary =
            key.currentContext!.findRenderObject() as RenderRepaintBoundary;
        await t.runAsync(() async {
          final img = await boundary.toImage(pixelRatio: 2);
          final png = await img.toByteData(format: ui.ImageByteFormat.png);
          File('${dir.path}/$screen-$lang.png')
              .writeAsBytesSync(png!.buffer.asUint8List());
          img.dispose();
        });
        t.view.physicalSize = const Size(320, 640);
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
      });
    }
  }
}
