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
import 'package:agrivision360/features/marketplace/data/market_repository.dart';
import 'package:agrivision360/features/marketplace/presentation/crop_listing_editor.dart';
import 'package:agrivision360/features/marketplace/presentation/enquiry_screen.dart';
import 'package:agrivision360/features/marketplace/presentation/listing_detail.dart';
import 'package:agrivision360/features/marketplace/presentation/market_screens.dart';
import 'package:agrivision360/features/marketplace/presentation/market_view_model.dart';
import 'package:agrivision360/features/marketplace/presentation/offer_screens.dart';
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
  final dir = Directory('../docs/stage-4/verification');
  final fixture = jsonDecode(
    File('${dir.path}/review-data.json').readAsStringSync(),
  ) as Map;
  final id = fixture['listing'] as int,
      offer = fixture['offer'] as int,
      enquiry = fixture['enquiry'] as int;
  for (final lang in ['en', 'ur']) {
    for (final screen in [
      'M17',
      'M18',
      'M19',
      'M20',
      'M21',
      'M22',
      'M23',
      'M24',
      'M35',
      'M36',
      'M37',
    ]) {
      testWidgets('$screen $lang renders authenticated review data', (t) async {
        t.view.devicePixelRatio = 1;
        t.view.physicalSize = const Size(390, 844);
        addTearDown(t.view.resetDevicePixelRatio);
        addTearDown(t.view.resetPhysicalSize);
        final isFarmer = ['M19', 'M20', 'M21', 'M22', 'M23'].contains(screen);
        final api = ApiClient(
          baseUrl: 'https://review.test',
          token: () => 'fixture',
          client: MockClient((req) async {
            final path = req.url.path;
            final key = {
              '/marketplace/listings': screen == 'M19' ? 'mine' : 'market',
              '/marketplace/listings/$id': screen == 'M24'
                  ? 'before'
                  : 'detail',
              '/marketplace/enquiries/$enquiry': 'enquiryDetail',
              '/marketplace/offers': screen == 'M36' ? 'submitted' : 'incoming',
              '/marketplace/offers/$offer': 'offerDetail',
              '/marketplace/notifications': 'notice',
              '/marketplace/options': 'options',
              '/marketplace/harvest-batches': 'batches',
              '/marketplace/report-targets/listing/$id': 'target',
            }[path];
            if (key == null) throw StateError(path);
            return http.Response.bytes(
              utf8.encode(jsonEncode(fixture[key])),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }),
        );
        final session = SessionController(AuthRepository(api), TokenStorage())
          ..account = Account(
            id: fixture[isFarmer ? 'farmer' : 'provider'],
            role: isFarmer ? AccountRole.farmer : AccountRole.provider,
            name: 'QA',
            phone: '',
            email: null,
            area: '',
            language: lang,
            visibility: 'hidden',
            categories: [],
            mustChangePassword: false,
          );
        final l = Locale(lang), theme = buildAppTheme(l), key = GlobalKey();
        final child = switch (screen) {
          'M17' || 'M19' => Scaffold(
            appBar: AppBar(
              title: Builder(
                builder: (c) => Text(
                  screen == 'M17'
                      ? AppLocalizations.of(c).marketplace
                      : AppLocalizations.of(c).myListings,
                  style: Theme.of(c).textTheme.titleLarge,
                ),
              ),
            ),
            body: MarketIndexScreen(mine: screen == 'M19'),
          ),
          'M18' => ListingDetail(id),
          'M20' => CropListingEditor(
            row: MarketListing.fromJson(fixture['mine']['data'][0]),
          ),
          'M21' => EnquiryScreen(enquiry: enquiry),
          'M22' || 'M36' => const OfferHub(),
          'M23' => OfferHub(id: offer),
          'M24' => OfferEditor(id),
          'M35' => const OfferHub(notifications: true),
          _ => MarketFormScreen.report(type: 'listing', id: id),
        };
        await t.pumpWidget(
          RepaintBoundary(
            key: key,
            child: MultiProvider(
              providers: [
                ChangeNotifierProvider.value(value: session),
                ChangeNotifierProvider(
                  create: (_) => MarketViewModel(MarketRepository(api)),
                ),
              ],
              child: MaterialApp(
                debugShowCheckedModeBanner: false,
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                locale: l,
                theme: theme.copyWith(
                  textTheme: theme.textTheme.apply(fontFamily: 'ReviewSans'),
                ),
                home: FarmDesign(child: child),
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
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
