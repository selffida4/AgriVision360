import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:agrivision360/core/network/api_client.dart';
import 'package:agrivision360/core/theme/app_theme.dart';
import 'package:agrivision360/core/ui/farm_design.dart';
import 'package:agrivision360/features/expenses/data/expense_repository.dart';
import 'package:agrivision360/features/expenses/presentation/crop_share_screen.dart';
import 'package:agrivision360/features/expenses/presentation/expense_editor.dart';
import 'package:agrivision360/features/expenses/presentation/expense_screen.dart';
import 'package:agrivision360/features/expenses/presentation/expense_view_model.dart';
import 'package:agrivision360/features/harvests/data/harvest_repository.dart';
import 'package:agrivision360/features/harvests/presentation/harvest_editor.dart';
import 'package:agrivision360/features/harvests/presentation/harvest_screen.dart';
import 'package:agrivision360/features/harvests/presentation/harvest_view_model.dart';
import 'package:agrivision360/features/harvests/presentation/loss_screen.dart';
import 'package:agrivision360/l10n/app_localizations.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Optional host review. Supply sanitized API responses from the disposable QA database.
/// Ordinary Flutter regression runs do not require a local response file or write screenshots.
void main() {
  const dataFile = String.fromEnvironment('STAGE3_REVIEW_DATA');
  if (dataFile.isEmpty) return;
  TestWidgetsFlutterBinding.ensureInitialized();
  final fixture = jsonDecode(File(dataFile).readAsStringSync()) as Map;
  final responses = fixture['responses'] as Map;
  final h = fixture['harvestPath'] as String,
      e = fixture['expensePath'] as String;
  final batch = fixture['batch'] as int,
      expense = fixture['expense'] as int,
      cycle = fixture['cycle'] as int;
  setUpAll(() async {
    for (final entry in {
      'ReviewSans': const String.fromEnvironment('STAGE3_REVIEW_FONT'),
      'MaterialIcons': const String.fromEnvironment('STAGE3_ICON_FONT'),
    }.entries) {
      final loader = FontLoader(entry.key)
        ..addFont(
          Future.value(
            ByteData.sublistView(File(entry.value).readAsBytesSync()),
          ),
        );
      await loader.load();
    }
  });

  for (final lang in ['en', 'ur']) {
    for (final scene in [
      'M14',
      'M15',
      'M16',
      'M26',
      'M27',
      'M32',
      'empty',
      'loading',
      'validation',
      'network-error',
    ]) {
      testWidgets('$lang $scene renders for review', (t) async {
        t.view.devicePixelRatio = 1;
        t.view.physicalSize = const Size(390, 844);
        addTearDown(t.view.resetDevicePixelRatio);
        addTearDown(t.view.resetPhysicalSize);
        final key = GlobalKey();
        final pending = Completer<http.Response>();
        final api = ApiClient(
          baseUrl: 'https://review.test',
          token: () => 'test',
          client: MockClient((request) async {
            if (scene == 'network-error') throw http.ClientException('Offline');
            if (scene == 'loading') return pending.future;
            final path = request.url.path;
            if (!responses.containsKey(path)) {
              throw StateError('Missing review resource $path');
            }
            final r = responses[path] as Map;
            return http.Response.bytes(
              utf8.encode(
                jsonEncode(
                  scene == 'empty'
                      ? {
                          ...r,
                          'data': [],
                          'balance': {
                            'harvested_kg': '0.000',
                            'remaining_kg': '0.000',
                            'remaining_maund': '0',
                            'loss_kg': '0.000',
                          },
                        }
                      : r,
                ),
              ),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }),
        );
        final locale = Locale(lang), theme = buildAppTheme(locale);
        final widget = switch (scene) {
          'M15' => HarvestEditor(id: batch),
          'M16' => LossScreen(batch: batch),
          'M26' => ExpenseScreen(path: '/expenses', cycle: cycle),
          'M27' => ExpenseEditor(id: expense),
          'M32' => CropShareScreen(id: expense),
          'validation' => const HarvestEditor(),
          _ => const HarvestScreen(path: '/harvests'),
        };
        final mediaScale = ValueNotifier<double>(1);
        addTearDown(mediaScale.dispose);
        await t.pumpWidget(
          RepaintBoundary(
            key: key,
            child: MultiProvider(
              providers: [
                ChangeNotifierProvider(
                  create: (_) =>
                      HarvestViewModel(HarvestRepository(api, h), (_) async {}),
                ),
                ChangeNotifierProvider(
                  create: (_) =>
                      ExpenseViewModel(ExpenseRepository(api, e), (_) async {}),
                ),
              ],
              child: MaterialApp(
                debugShowCheckedModeBanner: false,
                theme: theme.copyWith(
                  textTheme: theme.textTheme.apply(fontFamily: 'ReviewSans'),
                ),
                locale: locale,
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                builder: (c, child) => ValueListenableBuilder<double>(
                  valueListenable: mediaScale,
                  child: child,
                  builder: (ctx, scale, w) => MediaQuery(
                    data: MediaQuery.of(ctx)
                        .copyWith(textScaler: TextScaler.linear(scale)),
                    child: w!,
                  ),
                ),
                initialRoute: '/review',
                routes: {
                  '/': (_) => const Scaffold(),
                  '/review': (_) => FarmDesign(child: widget),
                },
              ),
            ),
          ),
        );
        if (scene == 'loading') {
          await t.pump();
          await t.pump(const Duration(milliseconds: 400));
        } else {
          await t.pumpAndSettle();
        }
        final l = AppLocalizations.of(t.element(find.byType(Scaffold).last));
        if (scene == 'validation') {
          await t.tap(find.text(l.farmSave));
          await t.pumpAndSettle();
          expect(find.text(l.requiredField), findsWidgets);
        }
        expect(t.takeException(), isNull);
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        await t.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: 2);
          final png = await image.toByteData(format: ui.ImageByteFormat.png);
          final directory = Directory('../docs/stage-3/verification')
            ..createSync(recursive: true);
          File('${directory.path}/$scene-$lang.png')
              .writeAsBytesSync(png!.buffer.asUint8List());
          image.dispose();
        });
        if (scene == 'loading') {
          pending.complete(http.Response(jsonEncode(responses[h]), 200));
          await t.pumpAndSettle();
        }
        t.view.physicalSize = const Size(320, 640);
        mediaScale.value = 1.6;
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
      });
    }
  }
}
