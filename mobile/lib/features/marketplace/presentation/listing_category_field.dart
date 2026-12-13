import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../data/market_repository.dart';

class ListingCategoryField extends StatelessWidget {
  const ListingCategoryField({
    super.key,
    required this.options,
    required this.type,
    required this.selected,
    required this.onChanged,
    this.error,
  });
  final MarketOptions options;
  final String type;
  final int? selected;
  final ValueChanged<int?> onChanged;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final labels = AppLocalizations.of(context);
    final values = options.categories.where(
      (category) => category.supports(type),
    );
    final value = values.any((c) => c.id == selected) ? selected : null;
    return DropdownButtonFormField<int>(
      key: ValueKey((type, value)),
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: labels.marketCategory,
        errorText: error,
      ),
      items: [
        for (final category in values)
          DropdownMenuItem(
            value: category.id,
            child: Text(
              category.label(Localizations.localeOf(context).languageCode),
            ),
          ),
      ],
      validator: (id) => id == null ? labels.requiredField : null,
      onChanged: onChanged,
    );
  }
}
