import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../l10n/app_localizations.dart';
import '../../../core/ui/farm_design.dart';
import 'agenda_widgets.dart';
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

  Future<bool> reload([int page = 1, bool syncReminders = true]) => context
      .read<ActivitiesViewModel>()
      .list(cycle: widget.cycle, number: page, syncReminders: syncReminders);
  Future<void> open(String path) async {
    await context.push(path);
    if (mounted) await reload();
  }

  @override
  Widget build(BuildContext c) {
    final vm = c.watch<ActivitiesViewModel>(),
        l = AppLocalizations.of(c),
        p = vm.page;
    final days = <String, List<CropActivity>>{};
    for (final item in p?.items ?? <CropActivity>[]) {
      (days[item.date] ??= []).add(item);
    }
    final agenda = <Widget>[];
    if (vm.error != null) {
      agenda.add(
        FarmNotice(
          requestError(l, vm.error!),
          icon: Icons.cloud_off_outlined,
          action: l.retry,
          onAction: reload,
        ),
      );
    } else if ((vm.busy && !vm.refreshingConfirmedPage) || p == null) {
      agenda.add(
        Semantics(
          label: l.calendarTitle,
          child: const Column(
            children: [
              LinearProgressIndicator(),
              SizedBox(height: 8),
              FarmPanel(child: SizedBox(height: 40, width: double.infinity)),
            ],
          ),
        ),
      );
    } else if (days.isEmpty) {
      agenda.add(
        FarmNotice(
          l.activityEmpty,
          icon: Icons.event_available_outlined,
          action: vm.date != null || vm.status != null ? l.resetFilters : null,
          onAction: () {
            vm.date = null;
            vm.status = null;
            reload(1, false);
          },
        ),
      );
    } else {
      if (vm.busy) agenda.add(const LinearProgressIndicator());
      for (final day in days.keys) {
        agenda.add(
          Padding(
            padding: const EdgeInsetsDirectional.only(top: 8, bottom: 4),
            child: Text(
              (l.localeName == 'en'
                      ? DateFormat('d MMMM', 'en')
                      : DateFormat.MMMMd(l.localeName))
                  .format(DateTime.parse(day)),
              style: Theme.of(c).textTheme.titleMedium,
            ),
          ),
        );
        for (final a in days[day]!) {
          agenda.add(
            Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 4),
              child: AgendaEntry(a, open: () => open('/activities/${a.id}')),
            ),
          );
        }
      }
    }
    return FarmDesign(
      child: Scaffold(
        appBar: farmBar(c, l.calendarTitle),
        bottomNavigationBar: widget.createPath == null
            ? null
            : FarmPrimaryAction(
                l.scheduleActivity,
                icon: Icons.add,
                onPressed: vm.busy ? null : () => open(widget.createPath!),
              ),
        body: SafeArea(
          child: ListView(
            padding: EdgeInsets.symmetric(
              horizontal: MediaQuery.sizeOf(c).width < 376 ? 12 : 20,
              vertical: 4,
            ),
            children: [
              const ReminderFeedback(),
              AgendaFilters(
                markedDays: vm.error == null ? vm.markedDays : {},
                date: vm.date,
                status: vm.status,
                enabled: true,
                onDate: (day) {
                  vm.date = day;
                  reload(1, false);
                },
                onStatus: (status) {
                  vm.status = status;
                  reload(1, false);
                },
              ),
              const SizedBox(height: 12),
              FarmReveal(
                child: Column(
                  key: ValueKey((
                    vm.busy,
                    vm.error?.code,
                    vm.date,
                    vm.status,
                    p?.page,
                  )),
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: agenda,
                ),
              ),
              if (p != null && p.last > 1 && vm.error == null)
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
                enabled: true,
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
