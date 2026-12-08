import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/ui/farm_design.dart';
import '../../../l10n/app_localizations.dart';
import '../models/crop_cycle.dart';
import 'cycle_screen.dart' show cropLabel, cycleStatus;

String groupedDecimal(String value) {
  final parts = value.split('.');
  parts[0] = parts[0].replaceAllMapped(
    RegExp(r'\d(?=(\d{3})+$)'),
    (m) => '${m[0]},',
  );
  return parts.join('.');
}

class CropOverview extends StatelessWidget {
  const CropOverview(this.record, {super.key});
  final CropCycle record;
  @override
  Widget build(BuildContext c) {
    final l = AppLocalizations.of(c), type = Theme.of(c).textTheme, r = record;
    final qty = r.quantity, kg = r.expectedKg, budget = r.budget;
    final unit = r.unit == 'kg' ? l.unitKg : l.unitMaund;
    String figure(String value, String unit) =>
        '\u2066${groupedDecimal(value)}\u2069 $unit';
    final source = qty == null ? null : figure(qty, unit);
    final harvest = kg == null ? source : figure(kg, l.unitKg);
    String day(String? value) => value == null
        ? l.notRecorded
        : (l.localeName == 'en'
                  ? DateFormat('d MMM yyyy', 'en')
                  : DateFormat.yMMMd(l.localeName))
              .format(DateTime.parse(value));
    final white = type.bodyMedium?.copyWith(color: Colors.white);
    Widget detail(String label, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: type.bodyMedium?.copyWith(color: FieldPalette.muted),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: type.titleMedium?.copyWith(color: FieldPalette.ink),
          ),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FarmPanel(
          highlight: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: FieldPalette.leaf,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.grass,
                      color: FieldPalette.badge,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: FieldPalette.badge,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 4,
                        ),
                        child: Text(
                          cycleStatus(l, r.status),
                          style: type.bodyMedium?.copyWith(
                            color: FieldPalette.forest,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                cropLabel(l, r.crop ?? l.notRecorded),
                style: type.headlineMedium?.copyWith(
                  fontSize: 30,
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                r.season == null ? l.notRecorded : l.seasonCaption(r.season!),
                style: white,
              ),
              if (r.farmName != null && r.fieldName != null)
                Text('${r.farmName} · ${r.fieldName}', style: white),
              const Divider(height: 20, color: FieldPalette.leaf),
              Text(l.expectedHarvestLabel, style: white),
              Text(
                harvest ?? l.notRecorded,
                style: type.headlineSmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (source != null && kg != null && (r.unit != 'kg' || qty != kg))
                Text(l.originalEntry(source), style: white),
            ],
          ),
        ),
        const SizedBox(height: 16),
        FarmPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.account_balance_wallet_outlined,
                    color: FieldPalette.action,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l.budgetHeading,
                      style: type.titleMedium?.copyWith(
                        color: FieldPalette.muted,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                budget == null
                    ? l.notRecorded
                    : '${l.rupeePrefix} \u2066${groupedDecimal(budget)}\u2069',
                style: type.headlineMedium?.copyWith(
                  color: FieldPalette.ink,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                r.actualSpent == null
                    ? l.expensesUnavailable
                    : '${l.expSpent} · ${l.rupeePrefix} \u2066${groupedDecimal(r.actualSpent!)}\u2069',
                style: type.bodyMedium?.copyWith(color: FieldPalette.muted),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        FarmPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l.cropDetails, style: type.titleMedium),
              const SizedBox(height: 8),
              const Divider(height: 1, color: FieldPalette.line),
              detail(l.sowingDateLabel, day(r.sowingDate)),
              const Divider(height: 1, color: FieldPalette.line),
              detail(l.expectedDate, day(r.expectedDate)),
              const Divider(height: 1, color: FieldPalette.line),
              detail(l.varietyName, r.variety ?? l.notRecorded),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: FieldPalette.wash,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              const Icon(Icons.info_outline, color: FieldPalette.action),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  r.recordedKg == null
                      ? l.noRecorded
                      : '${l.recordedHarvest} · ${figure(r.recordedKg!, l.unitKg)}',
                  style: type.bodyMedium?.copyWith(color: FieldPalette.muted),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
