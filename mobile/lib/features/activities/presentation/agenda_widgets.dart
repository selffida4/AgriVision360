import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/ui/farm_design.dart';
import '../../../l10n/app_localizations.dart';
import '../models/crop_activity.dart';
import 'activity_screens.dart' show activityLabel, pickActivityDate;

const calendarStatuses = [
  'scheduled',
  'postponed',
  'completed',
  'cancelled',
  'overdue',
];

class AgendaFilters extends StatelessWidget {
  const AgendaFilters({
    super.key,
    required this.date,
    required this.status,
    required this.enabled,
    required this.markedDays,
    required this.onDate,
    required this.onStatus,
  });
  final String? date, status;
  final bool enabled;
  final Set<String> markedDays;
  final ValueChanged<String?> onDate, onStatus;
  @override
  Widget build(BuildContext c) {
    final l = AppLocalizations.of(c), lang = l.localeName;
    final focus = date == null ? DateTime.now() : DateTime.parse(date!);
    final start = DateTime(
      focus.year,
      focus.month,
      focus.day - focus.weekday + 1,
    );
    final current = DateTime.now().toIso8601String().split('T').first;
    final end = DateTime(start.year, start.month, start.day + 6);
    final month = DateFormat.yMMMM(lang);
    Future<void> pick() async {
      final day = await pickActivityDate(c, date);
      if (day != null && c.mounted) onDate(day);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                start.month == end.month
                    ? month.format(start)
                    : '${month.format(start)} – ${month.format(end)}',
                style: Theme.of(c).textTheme.titleLarge
                    ?.copyWith(color: FieldPalette.ink),
              ),
            ),
            IconButton(
              onPressed: enabled ? pick : null,
              tooltip: l.plannedDate,
              icon: const Icon(
                Icons.calendar_today_outlined,
                color: FieldPalette.action,
              ),
            ),
          ],
        ),
        Material(
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: FieldPalette.line),
          ),
          child: LayoutBuilder(
            builder: (c, limits) {
              final scale = MediaQuery.textScalerOf(c).scale(14) / 14;
              final width = (limits.maxWidth / 7).clamp(
                48.0 * scale.clamp(1.0, 3.0),
                double.infinity,
              );
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (int i = 0; i < 7; i++)
                      Builder(
                        builder: (c) {
                          final day = DateTime(
                            start.year,
                            start.month,
                            start.day + i,
                          );
                          final iso = day.toIso8601String().split('T').first,
                              selected = date == iso;
                          final highlighted =
                              selected || (date == null && current == iso);
                          final marked = markedDays.contains(iso);
                          return Semantics(
                            button: true,
                            selected: selected,
                            enabled: enabled,
                            label: DateFormat.yMMMMEEEEd(lang).format(day),
                            hint: marked ? l.hasActivities : null,
                            onTap: enabled ? () => onDate(iso) : null,
                            child: ExcludeSemantics(
                              child: SizedBox(
                                width: width,
                                child: InkWell(
                                  onTap: enabled ? () => onDate(iso) : null,
                                  borderRadius: BorderRadius.circular(12),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 8,
                                    ),
                                    child: Column(
                                      children: [
                                        Text(
                                          lang == 'en'
                                              ? DateFormat(
                                                  'EEEEE',
                                                  lang,
                                                ).format(day)
                                              : DateFormat.E(lang).format(day),
                                          style: Theme.of(c).textTheme.bodySmall
                                              ?.copyWith(
                                                color: FieldPalette.muted,
                                              ),
                                        ),
                                        const SizedBox(height: 4),
                                        AnimatedContainer(
                                          duration: FarmMotion.duration(
                                            c,
                                            FarmMotion.press,
                                          ),
                                          curve: FarmMotion.curve,
                                          constraints: const BoxConstraints(
                                            minHeight: 36,
                                            minWidth: 36,
                                          ),
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(
                                            color: selected
                                                ? FieldPalette.wash
                                                : Colors.transparent,
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                            border: Border.all(
                                              color:
                                                  highlighted || current == iso
                                                  ? FieldPalette.action
                                                  : Colors.transparent,
                                            ),
                                          ),
                                          child: Text(
                                            DateFormat.d(lang).format(day),
                                            style: Theme.of(c)
                                                .textTheme
                                                .titleMedium,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Container(
                                          width: 4,
                                          height: 4,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: marked
                                                ? FieldPalette.action
                                                : Colors.transparent,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                  ],
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            FilterChip(
              label: Text(l.anyDate),
              showCheckmark: false,
              selected: date == null,
              disabledColor: FieldPalette.wash,
              backgroundColor: Colors.white,
              selectedColor: FieldPalette.badge,
              shape: const StadiumBorder(),
              labelStyle: Theme.of(c).textTheme.bodyMedium?.copyWith(
                color: FieldPalette.forest,
                fontWeight: FontWeight.w600,
              ),
              side: BorderSide(
                color: date == null ? FieldPalette.badge : FieldPalette.line,
              ),
              onSelected: enabled ? (_) => onDate(null) : null,
            ),
            PopupMenuButton<String>(
              tooltip: l.activityStatusLabel,
              enabled: enabled,
              initialValue: status ?? 'all',
              onSelected: (s) => onStatus(s == 'all' ? null : s),
              itemBuilder: (_) => [
                for (final k in ['all', ...calendarStatuses])
                  CheckedPopupMenuItem(
                    value: k,
                    checked: k == (status ?? 'all'),
                    child: Text(k == 'all' ? l.anyStatus : activityLabel(l, k)),
                  ),
              ],
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Align(
                  widthFactor: 1,
                  heightFactor: 1,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: ShapeDecoration(
                      color: Colors.white,
                      shape: const StadiumBorder(
                        side: BorderSide(color: FieldPalette.line),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            status == null
                                ? l.anyStatus
                                : activityLabel(l, status!),
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.keyboard_arrow_down,
                          size: 18,
                          color: FieldPalette.muted,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

IconData categoryIcon(String category) => switch (category) {
  'field_preparation' => Icons.agriculture_outlined,
  'planting' => Icons.eco_outlined,
  'irrigation' => Icons.water_drop_outlined,
  'fertilizer_application' => Icons.science_outlined,
  'pest_management' => Icons.bug_report_outlined,
  'harvesting' => Icons.grass,
  _ => Icons.event_note_outlined,
};

class AgendaEntry extends StatelessWidget {
  const AgendaEntry(this.activity, {super.key, required this.open});
  final CropActivity activity;
  final VoidCallback open;
  @override
  Widget build(BuildContext c) {
    final l = AppLocalizations.of(c), a = activity;
    final colors = switch (a.overdue ? 'overdue' : a.status) {
      'completed' => FieldPalette.completed,
      'scheduled' => FieldPalette.scheduled,
      'cancelled' => FieldPalette.cancelled,
      'overdue' || 'postponed' => FieldPalette.postponed,
      _ => (FieldPalette.muted, FieldPalette.wash),
    };
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: FieldPalette.line),
      ),
      child: InkWell(
        onTap: open,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colors.$2,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  a.type == 'other' && a.status == 'completed'
                      ? Icons.check
                      : categoryIcon(a.type),
                  color: colors.$1,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      activityLabel(l, a.type),
                      style: Theme.of(c).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      [
                        activityLabel(l, a.status),
                        if (a.overdue) l.overdueLabel,
                      ].join(' · '),
                      style: Theme.of(c).textTheme.bodyMedium?.copyWith(
                        color: colors.$1,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.arrow_forward_ios,
                size: 16,
                color: FieldPalette.muted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
