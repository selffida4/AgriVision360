import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:agrivision360/core/network/api_client.dart';
import 'package:agrivision360/core/theme/app_theme.dart';
import 'package:agrivision360/core/ui/farm_design.dart';
import 'package:agrivision360/features/reports/data/report_repository.dart';
import 'package:agrivision360/features/reports/presentation/report_view_model.dart';
import 'package:agrivision360/features/reports/presentation/report_screen.dart';
import 'package:agrivision360/features/reports/presentation/advice_screen.dart';
import 'package:agrivision360/l10n/app_localizations.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const font = String.fromEnvironment('REVIEW_FONT');
  final dir = Directory('../docs/stage-6/verification');
  final fixture = jsonDecode(
    File('${dir.path}/review-data.json').readAsStringSync(),
  ) as Map;
  if (font.isNotEmpty) {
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
  }
  for (final lang in ['en', 'ur']) {
    for (final scene in ['M11', 'M30', 'M31', 'print', 'stale-checklist']) {
      testWidgets('$scene $lang uses confirmed data and localized controls', (
        t,
      ) async {
        t.view.devicePixelRatio = 1;
        t.view.physicalSize = const Size(390, 844);
        addTearDown(t.view.resetDevicePixelRatio);
        addTearDown(t.view.resetPhysicalSize);
        int writes = 0;
        final api = ApiClient(
          baseUrl: 'https://review.test',
          token: () => 'fixture',
          client: MockClient((r) async {
            dynamic data;
            if (r.method == 'POST') {
              writes++;
              if (scene == 'stale-checklist') {
                final v = jsonDecode(r.body) as Map;
                expect(v['exclude_unsold'], true);
                expect(v['revision'], fixture['closure']['revision']);
                return http.Response('{}', 409);
              }
              data = [];
            } else if (r.url.path.endsWith('/closure')) {
              data = scene == 'stale-checklist'
                  ? {
                      ...fixture['closure'] as Map,
                      'can_close': true,
                      'report': {...fixture['report'] as Map, 'estimates': []},
                    }
                  : fixture['closure'];
            } else if (r.url.path.endsWith('/crops')) {
              data = fixture['choices'];
            } else if (r.url.path.endsWith('/recommendations')) {
              data = fixture['advice'];
            } else {
              data = fixture['report'];
            }
            return http.Response.bytes(
              utf8.encode(jsonEncode({'data': data})),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }),
        );
        final repo = ReportRepository(api),
            key = GlobalKey(),
            locale = Locale(lang),
            theme = buildAppTheme(locale);
        await t.pumpWidget(
          RepaintBoundary(
            key: key,
            child: MultiProvider(
              providers: [
                ChangeNotifierProvider(create: (_) => ReportViewModel(repo)),
                ChangeNotifierProvider(create: (_) => AdviceViewModel(repo)),
              ],
              child: MaterialApp(
                debugShowCheckedModeBanner: false,
                locale: locale,
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                theme: font.isEmpty
                    ? theme
                    : theme.copyWith(
                        textTheme: theme.textTheme.apply(
                          fontFamily: 'ReviewSans',
                        ),
                      ),
                home: FarmDesign(
                  child: scene == 'M30'
                      ? const AdviceScreen()
                      : ReportScreen(
                          fixture['id'],
                          checklist:
                              scene == 'M11' || scene == 'stale-checklist',
                        ),
                ),
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        final l = AppLocalizations.of(t.element(find.byType(Scaffold).last));
        if (scene == 'print') {
          await t.scrollUntilVisible(find.text(l.reportPrintPreview), 300);
          await t.tap(find.text(l.reportPrintPreview));
          await t.pumpAndSettle();
          expect(find.text('AgriVision360'), findsOneWidget);
        }
        if (scene == 'M11' || scene == 'stale-checklist') {
          final close = find.widgetWithText(FilledButton, l.closeCrop);
          await t.scrollUntilVisible(close, 180);
          expect(t.widget<FilledButton>(close).onPressed, isNull);
          if (scene == 'stale-checklist') {
            for (final label in [
              l.allSalesRecorded,
              l.allExpensesRecorded,
              l.excludeUnsold,
            ]) {
              await t.ensureVisible(find.text(label));
              await t.tap(find.text(label));
              await t.pumpAndSettle();
            }
            await t.ensureVisible(close);
            await t.tap(close);
            await t.pumpAndSettle();
            expect(writes, 0);
            await t.tap(find.text(l.mkConfirm));
            await t.pumpAndSettle();
            expect(writes, 1);
            expect(find.text(l.closureConflict), findsOneWidget);
          } else {
            await t.drag(find.byType(ListView).first, const Offset(0, 1000));
            await t.pumpAndSettle();
          }
        }
        if (font.isNotEmpty && scene != 'stale-checklist') {
          final boundary =
              key.currentContext!.findRenderObject() as RenderRepaintBoundary;
          await t.runAsync(() async {
            final image = await boundary.toImage(pixelRatio: 2);
            final png = await image.toByteData(format: ui.ImageByteFormat.png);
            File('${dir.path}/$scene-$lang.png')
                .writeAsBytesSync(png!.buffer.asUint8List());
            image.dispose();
          });
        }
        if (scene == 'M30') {
          final button = find.text(l.dismissAdvice).first;
          await t.ensureVisible(button);
          await t.tap(button);
          await t.pumpAndSettle();
          expect(find.text(l.noAdvice), findsOneWidget);
          expect(writes, 1);
        }
        t.view.physicalSize = const Size(320, 640);
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
      });
    }
  }
}
