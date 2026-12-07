import 'dart:async';
import 'dart:convert';

import 'package:agrivision360/core/network/api_client.dart';
import 'package:agrivision360/features/farms/data/farms_repository.dart';
import 'package:agrivision360/features/farms/presentation/farm_editor.dart';
import 'package:agrivision360/features/farms/presentation/farm_screens.dart';
import 'package:agrivision360/features/farms/presentation/farms_view_model.dart';
import 'package:agrivision360/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

FarmsViewModel model(Future<http.Response> Function(http.Request) call) =>
    FarmsViewModel(
      FarmsRepository(
        ApiClient(
          baseUrl: 'https://example.test/api/v1',
          client: MockClient(call),
          token: () => 'fixture',
        ),
      ),
      (_) async {},
    );
Widget app(FarmsViewModel vm, Widget screen, String locale) =>
    ChangeNotifierProvider.value(
      value: vm,
      child: MaterialApp(
        locale: Locale(locale),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: screen),
      ),
    );

void main() {
  test('paged farm reads keep prior results on network failure and reject duplicate writes', () async {
    final gate = Completer<http.Response>();
    var requests = 0;
    final vm = model((r) async {
      requests++;
      expect(r.headers['Authorization'], 'Bearer fixture');
      if (r.method == 'POST') return gate.future;
      if (r.url.queryParameters['page'] == '2') {
        throw http.ClientException('offline');
      }
      return http.Response(
        jsonEncode({
          'data': [
            {
              'id': 1,
              'name': 'One',
              'location': 'Town',
              'archived': false,
              'fields_count': 2,
            },
          ],
          'meta': {'current_page': 1, 'last_page': 2},
        }),
        200,
      );
    });
    expect(await vm.list(), true);
    expect(vm.lastPage, 2);
    expect(await vm.list(2), false);
    expect(vm.records.single.fieldCount, 2);
    final first = vm.manage(1, null, archive: true);
    expect(await vm.manage(1, null, archive: true), false);
    gate.complete(http.Response('{"data":null}', 200));
    expect(await first, true);
    expect(requests, 3);
  });
  for (final locale in ['en', 'ur']) {
    testWidgets(
      '$locale farm list renders loading, empty, retry and confirmed content',
      (tester) async {
        final read = Completer<http.Response>();
        var count = 0;
        final vm = model((r) async {
          switch (++count) {
            case 1:
              return read.future;
            case 2:
              return http.Response('{"code":"unavailable"}', 503);
            default:
              return http.Response(
                '{"data":[{"id":1,"name":"Chak 45","location":"Vehari","archived":false,"fields_count":2}],"meta":{"current_page":1,"last_page":1}}',
                200,
              );
          }
        });
        await tester.pumpWidget(app(vm, const FarmScreen(), locale));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.byType(LinearProgressIndicator), findsOneWidget);
        read.complete(
          http.Response(
            '{"data":[],"meta":{"current_page":1,"last_page":1}}',
            200,
          ),
        );
        await tester.pumpAndSettle();
        final loc = AppLocalizations.of(
          tester.element(find.byType(FarmScreen)),
        );
        expect(find.text(loc.emptyFarms), findsOneWidget);
        await vm.list();
        await tester.pumpAndSettle();
        await tester.tap(find.text(loc.retry));
        await tester.pumpAndSettle();
        expect(find.text('Chak 45'), findsOneWidget);
        expect(
          Directionality.of(tester.element(find.text('Chak 45'))),
          locale == 'ur' ? TextDirection.rtl : TextDirection.ltr,
        );
      },
    );
    for (final field in [false, true]) {
      testWidgets(
        '$locale ${field ? "field" : "farm"} editor retains the draft after a server validation error',
        (tester) async {
          final vm = model((r) async {
            final json = jsonDecode(r.body);
            expect(json['name'], 'North');
            if (field) {
              expect(json['area'], '2.125');
              expect(json['area_unit'], 'kanal');
            }
            return http.Response('{"errors":{"location":["Invalid"]}}', 422);
          });
          await tester.pumpWidget(
            app(
              vm,
              FarmEditor(isField: field, farmId: field ? 1 : null),
              locale,
            ),
          );
          final loc = AppLocalizations.of(
            tester.element(find.byType(FarmEditor)),
          );
          await tester.enterText(find.byType(TextFormField).at(0), 'North');
          await tester.enterText(find.byType(TextFormField).at(1), 'Vehari');
          if (field) {
            await tester.enterText(find.byType(TextFormField).at(2), '2.125');
            final units = find.byType(DropdownButtonFormField<String>);
            await tester.ensureVisible(units);
            await tester.tap(units);
            await tester.pumpAndSettle();
            await tester.tap(find.text(loc.kanalUnit).last);
            await tester.pumpAndSettle();
          }
          final save = find.text(loc.farmSave);
          await tester.ensureVisible(save);
          await tester.tap(save);
          await tester.pumpAndSettle();
          expect(vm.error?.status, 422);
          await tester.ensureVisible(find.byType(TextFormField).first);
          await tester.pumpAndSettle();
          expect(find.text('North'), findsOneWidget);
          expect(find.text(loc.checkFarmValue), findsOneWidget);
        },
      );
    }
  }
}
