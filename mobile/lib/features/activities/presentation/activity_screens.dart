import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../l10n/app_localizations.dart';
import '../../auth/presentation/form_elements.dart';
import '../../farms/presentation/farm_screens.dart';
import '../data/reminder_coordinator.dart';
import '../models/crop_activity.dart';
import 'activities_view_model.dart';

const activityTypes = [
  'field_preparation',
  'planting',
  'irrigation',
  'fertilizer_application',
  'pest_management',
  'harvesting',
  'other',
];
String activityLabel(AppLocalizations l, String k) => switch (k) {
  'field_preparation' => l.typePrep,
  'planting' => l.typePlant,
  'irrigation' => l.typeWater,
  'fertilizer_application' => l.typeFeed,
  'pest_management' => l.typePest,
  'harvesting' => l.typeHarvest,
  'other' => l.typeOther,
  'scheduled' => l.scheduledLabel,
  'postponed' => l.postponedLabel,
  'completed' => l.cropCompleted,
  'cancelled' => l.cancelledLabel,
  'overdue' => l.overdueLabel,
  _ => k,
};
Future<String?> pickActivityDate(BuildContext c, String? current) async {
  final date = await showDatePicker(
    context: c,
    initialDate: DateTime.tryParse(current ?? '') ?? DateTime.now(),
    firstDate: DateTime(1),
    lastDate: DateTime(9999, 12, 31),
  );
  return date?.toIso8601String().split('T').first;
}

String localizedDay(AppLocalizations l, String iso) =>
    DateFormat.yMMMd(l.localeName).format(DateTime.parse(iso));

class ReminderFeedback extends StatelessWidget {
  const ReminderFeedback({super.key});
  @override
  Widget build(BuildContext c) {
    final reminder = c.watch<ReminderCoordinator>();
    final l = AppLocalizations.of(c);
    if (reminder.access == 'ready') return const SizedBox.shrink();
    final message = switch (reminder.access) {
      'notifications' => l.reminderBlocked,
      'exact' => l.alarmBlocked,
      _ => l.reminderUnavailable,
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(liveRegion: true, child: Text(message)),
            TextButton(
              onPressed: reminder.access == 'unavailable'
                  ? reminder.refresh
                  : reminder.permissions,
              child: Text(
                reminder.access == 'unavailable'
                    ? l.retry
                    : l.managePermissions,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ActivityCalendar extends StatefulWidget {
  const ActivityCalendar({super.key, this.cycle, this.createPath});
  final int? cycle;
  final String? createPath;
  @override
  State<ActivityCalendar> createState() => _CalendarState();
}

class _CalendarState extends State<ActivityCalendar> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) reload();
    });
  }

  Future<bool> reload([int page = 1]) => context
      .read<ActivitiesViewModel>()
      .list(cycle: widget.cycle, number: page);
  Future<void> open(String path) async {
    await context.push(path);
    if (mounted) await reload();
  }

  @override
  Widget build(BuildContext c) {
    final vm = c.watch<ActivitiesViewModel>(),
        l = AppLocalizations.of(c),
        p = vm.page;
    return Scaffold(
      appBar: AppBar(title: Text(l.calendarTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            FarmFeedback(busy: vm.busy, error: vm.error, retry: reload),
            const ReminderFeedback(),
            if (widget.createPath != null)
              FilledButton.icon(
                onPressed: vm.busy ? null : () => open(widget.createPath!),
                icon: const Icon(Icons.add),
                label: Text(l.scheduleActivity),
              ),
            ListTile(
              leading: const Icon(Icons.calendar_month),
              title: Text(l.plannedDate),
              subtitle: Text(
                vm.date == null ? l.anyDate : localizedDay(l, vm.date!),
              ),
              onTap: vm.busy
                  ? null
                  : () async {
                      final date = await pickActivityDate(c, vm.date);
                      if (date != null && mounted) {
                        vm.date = date;
                        await reload();
                      }
                    },
              trailing: vm.date == null
                  ? null
                  : IconButton(
                      tooltip: l.anyDate,
                      icon: const Icon(Icons.clear),
                      onPressed: vm.busy
                          ? null
                          : () {
                              vm.date = null;
                              reload();
                            },
                    ),
            ),
            DropdownButtonFormField<String>(
              initialValue: vm.status,
              decoration: InputDecoration(labelText: l.activityStatusLabel),
              items: [
                DropdownMenuItem(value: null, child: Text(l.anyStatus)),
                for (final k in [
                  'scheduled',
                  'postponed',
                  'completed',
                  'cancelled',
                  'overdue',
                ])
                  DropdownMenuItem(value: k, child: Text(activityLabel(l, k))),
              ],
              onChanged: vm.busy
                  ? null
                  : (s) {
                      vm.status = s;
                      reload();
                    },
            ),
            if (p != null && p.items.isEmpty)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(l.activityEmpty),
              ),
            if (p != null)
              for (final a in p.items)
                Card(
                  child: ListTile(
                    title: Text(activityLabel(l, a.type)),
                    subtitle: Text(
                      '${localizedDay(l, a.date)} · ${activityLabel(l, a.status)}${a.overdue ? ' · ${l.overdueLabel}' : ''}',
                    ),
                    onTap: () => open('/activities/${a.id}'),
                  ),
                ),
            if (p != null && p.last > 1)
              Wrap(
                children: [
                  TextButton(
                    onPressed: !vm.busy && p.page > 1
                        ? () => reload(p.page - 1)
                        : null,
                    child: Text(l.prevPageLabel),
                  ),
                  TextButton(
                    onPressed: !vm.busy && p.page < p.last
                        ? () => reload(p.page + 1)
                        : null,
                    child: Text(l.nextPageLabel),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class ActivityScreen extends StatefulWidget {
  const ActivityScreen({super.key, this.id, this.farm, this.field, this.cycle});
  final int? id, farm, field, cycle;
  @override
  State<ActivityScreen> createState() => _ActivityState();
}

class _ActivityState extends State<ActivityScreen> {
  final description = TextEditingController();
  final form = GlobalKey<FormState>();
  String? type, date;
  bool editing = false;
  @override
  void initState() {
    super.initState();
    editing = widget.id == null;
    if (!editing) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) load();
      });
    }
  }

  Future<void> load() async {
    final vm = context.read<ActivitiesViewModel>();
    final id = widget.id ?? vm.record?.id;
    if (id != null && await vm.get(id) && mounted) {
      draft(vm.record!);
    }
  }

  void draft(CropActivity r) {
    type = r.type;
    date = r.date;
    description.text = r.description ?? '';
  }

  @override
  void dispose() {
    description.dispose();
    super.dispose();
  }

  Future<void> action(String name) async {
    final l = AppLocalizations.of(context),
        vm = context.read<ActivitiesViewModel>();
    String? day;
    if (name == 'postpone') {
      day = await pickActivityDate(context, vm.record!.date);
      if (day == null || !mounted) return;
    } else {
      final label = name == 'complete' ? l.completeAction : l.cancelActivity;
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(label),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text(l.farmCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(label),
            ),
          ],
        ),
      );
      if (ok != true || !mounted) return;
    }
    final success = await vm.change(name, day);
    if (!mounted) return;
    if (success) {
      draft(vm.record!);
      showStatus(context, l.activitySaved);
    } else if (vm.error?.status == 409) {
      showStatus(context, l.staleActivity);
      await load();
    }
  }

  Future<void> save() async {
    if (!form.currentState!.validate()) return;
    final vm = context.read<ActivitiesViewModel>(),
        l = AppLocalizations.of(context);
    final ok = await vm.save(
      ActivityDraft(type!, date!, description.text.trim()),
      farm: widget.farm,
      field: widget.field,
      cycle: widget.cycle,
    );
    if (!mounted) return;
    if (ok) {
      showStatus(context, l.activitySaved);
      setState(() => editing = false);
    } else if (vm.error?.status == 409 && vm.record != null) {
      showStatus(context, l.staleActivity);
      await load();
      if (mounted) setState(() => editing = false);
    }
  }

  @override
  Widget build(BuildContext c) {
    final vm = c.watch<ActivitiesViewModel>(),
        r = vm.record,
        l = AppLocalizations.of(c),
        errors = vm.error?.fields ?? {};
    return Scaffold(
      appBar: AppBar(
        title: Text(
          editing
              ? (r == null ? l.scheduleActivity : l.editActivity)
              : r == null
              ? l.calendarTitle
              : activityLabel(l, r.type),
        ),
      ),
      body: Form(
        key: form,
        child: FormColumn(
          children: [
            FarmFeedback(
              busy: vm.busy,
              error: errors.isEmpty ? vm.error : null,
              retry: !editing && widget.id != null ? load : null,
            ),
            const ReminderFeedback(),
            if (editing) ...[
              DropdownButtonFormField<String>(
                initialValue: type,
                decoration: InputDecoration(
                  labelText: l.activityType,
                  errorText: errors.containsKey('type')
                      ? l.checkFarmValue
                      : null,
                ),
                items: [
                  for (final k in activityTypes)
                    DropdownMenuItem(
                      value: k,
                      child: Text(activityLabel(l, k)),
                    ),
                ],
                onChanged: vm.busy ? null : (v) => setState(() => type = v),
                validator: (v) => v == null ? l.requiredField : null,
              ),
              FormField<String>(
                validator: (_) => date == null ? l.requiredField : null,
                builder: (field) => InputDecorator(
                  decoration: InputDecoration(
                    labelText: l.plannedDate,
                    errorText:
                        field.errorText ??
                        (errors.containsKey('planned_date')
                            ? l.checkFarmValue
                            : null),
                  ),
                  child: TextButton(
                    onPressed: vm.busy
                        ? null
                        : () async {
                            final v = await pickActivityDate(c, date);
                            if (mounted && v != null) {
                              setState(() => date = v);
                              field.didChange(v);
                            }
                          },
                    child: Text(
                      date == null ? l.plannedDate : localizedDay(l, date!),
                    ),
                  ),
                ),
              ),
              TextFormField(
                controller: description,
                enabled: !vm.busy,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: l.activityDescription,
                  errorText: errors.containsKey('description')
                      ? l.checkFarmValue
                      : null,
                ),
              ),
              Text(l.todayLocal),
              FilledButton(
                onPressed: vm.busy ? null : save,
                child: Text(l.farmSave),
              ),
            ] else if (r != null) ...[
              Text('${l.plannedDate} · ${localizedDay(l, r.date)}'),
              Text(activityLabel(l, r.status)),
              if (r.overdue) Text(l.overdueLabel),
              if (r.description?.isNotEmpty == true) Text(r.description!),
              if (r.completed != null)
                Text('${l.completedDate} · ${localizedDay(l, r.completed!)}'),
              if (r.active && !r.readOnly) ...[
                if (errors.containsKey('planned_date')) Text(l.laterDate),
                OutlinedButton(
                  onPressed: vm.busy
                      ? null
                      : () {
                          draft(r);
                          setState(() => editing = true);
                        },
                  child: Text(l.editActivity),
                ),
                FilledButton(
                  onPressed: vm.busy ? null : () => action('complete'),
                  child: Text(l.completeAction),
                ),
                OutlinedButton(
                  onPressed: vm.busy ? null : () => action('postpone'),
                  child: Text(l.postponeAction),
                ),
                TextButton(
                  onPressed: vm.busy ? null : () => action('cancel'),
                  child: Text(l.cancelActivity),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
