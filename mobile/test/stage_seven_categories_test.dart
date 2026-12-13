import 'package:agrivision360/features/marketplace/data/market_repository.dart';
import 'package:agrivision360/features/marketplace/presentation/listing_category_field.dart';
import 'package:agrivision360/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final custom = ListingCategory.fromJson({
    'id': 76,
    'family': 'services',
    'legacy_key': null,
    'name_en': 'Field preparation',
    'name_ur': 'زمین کی تیاری',
  });
  final labour = ListingCategory.fromJson({
    'id': 77,
    'family': 'services',
    'legacy_key': 'labour',
    'name_en': 'Labour',
    'name_ur': 'مزدوری',
  });

  test('custom labels inherit allowed types while original service identifiers stay distinct', () {
    expect(custom.supports('labour'), isTrue);
    expect(custom.supports('agricultural_services'), isTrue);
    expect(custom.supports('crop'), isFalse);
    expect(labour.supports('agricultural_services'), isFalse);
  });

  for (final language in ['en', 'ur']) {
    testWidgets('active category label and selection in $language', (
      tester,
    ) async {
      int? chosen;
      await tester.pumpWidget(
        MaterialApp(
          locale: Locale(language),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ListingCategoryField(
              type: 'agricultural_services',
              selected: null,
              options: (categories: [custom, labour], reasons: [], units: {}),
              onChanged: (v) => chosen = v,
            ),
          ),
        ),
      );
      await tester.tap(find.byType(DropdownButtonFormField<int>));
      await tester.pumpAndSettle();
      expect(find.text(labour.label(language)), findsNothing);
      await tester.tap(find.text(custom.label(language)).last);
      await tester.pumpAndSettle();
      expect(chosen, 76);
    });
  }
}
