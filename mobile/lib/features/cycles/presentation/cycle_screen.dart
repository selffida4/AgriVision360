import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../l10n/app_localizations.dart';
import '../../farms/presentation/farm_screens.dart';
import '../../auth/presentation/form_elements.dart';
import 'cycles_view_model.dart';

String cycleStatus(AppLocalizations l, String status) => switch (status) {
  'planned' => l.cropPlanned,
  'growing' => l.cropGrowing,
  'harvested' => l.cropHarvested,
  'completed' => l.cropCompleted,
  'archived' => l.farmArchived,
  _ => status,
};
String cropLabel(AppLocalizations l, String name) => switch (name) {
  'wheat' => l.wheatCrop,
  'rice' => l.riceCrop,
  'cotton' => l.cottonCrop,
  'maize' => l.maizeCrop,
  'sugarcane' => l.sugarcaneCrop,
  'potato' => l.potatoCrop,
  'onion' => l.onionCrop,
  'tomato' => l.tomatoCrop,
  'mango' => l.mangoCrop,
  'citrus' => l.citrusCrop,
  'fodder' => l.fodderCrop,
  'pulses' => l.pulsesCrop,
  _ => name,
};

class CycleScreen extends StatefulWidget {
  const CycleScreen({
    super.key,
    required this.path,
    this.id,
    required this.readOnly,
  });
  final String path;
  final int? id;
  final bool readOnly;
  @override
  State<CycleScreen> createState() => _CycleScreenState();
}

class _CycleScreenState extends State<CycleScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) reload();
    });
  }

  Future<bool> reload() => context.read<CyclesViewModel>().load(id: widget.id);
  Future<void> open(String path) async {
    await context.push(path);
    if (mounted) await reload();
  }

  Future<void> change(String action, String label) async {
    final l = AppLocalizations.of(context);
    final accept = await showDialog<bool>(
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
    if (accept != true || !mounted) return;
    final vm = context.read<CyclesViewModel>();
    if (await vm.transition(widget.id!, action)) {
      if (mounted) showStatus(context, l.cycleUpdated);
    } else if (mounted && vm.error?.status == 409) {
      showStatus(context, l.staleCycle);
      await reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context),
        vm = context.watch<CyclesViewModel>();
    final r = vm.record, p = vm.page;
    String date(String? value) => value == null
        ? l.notRecorded
        : DateFormat.yMMMd(l.localeName).format(DateTime.parse(value));
    Widget row(String label, String value) =>
        ListTile(title: Text(label), subtitle: Text(value));
    final children = <Widget>[
      FarmFeedback(busy: vm.busy, error: vm.error, retry: reload),
    ];
    if (widget.id == null && p != null) {
      if (!widget.readOnly && !p.parentArchived) {
        children.add(
          FilledButton(
            onPressed: () => open('${widget.path}/new'),
            child: Text(l.newCycle),
          ),
        );
      }
      if (p.items.isEmpty) children.add(Text(l.emptyHistory));
      for (final c in p.items) {
        children.add(
          Card(
            child: ListTile(
              title: Text(cropLabel(l, c.crop ?? l.notRecorded)),
              subtitle: Text(cycleStatus(l, c.status)),
              onTap: () => open(
                '${widget.path}/${c.id}${widget.readOnly ? '?readonly=1' : ''}',
              ),
            ),
          ),
        );
      }
      if (p.last > 1) {
        children.add(
          Wrap(
            children: [
              TextButton(
                onPressed: p.page > 1 && !vm.busy
                    ? () => vm.load(number: p.page - 1)
                    : null,
                child: Text(l.prevPageLabel),
              ),
              TextButton(
                onPressed: p.page < p.last && !vm.busy
                    ? () => vm.load(number: p.page + 1)
                    : null,
                child: Text(l.nextPageLabel),
              ),
            ],
          ),
        );
      }
    } else if (r != null) {
      children.addAll([
        row(l.planStatus, cycleStatus(l, r.status)),
        row(l.varietyName, r.variety ?? l.notRecorded),
        row(l.seasonName, r.season ?? l.notRecorded),
        row(l.sowingDateLabel, date(r.sowingDate)),
        row(l.expectedDate, date(r.expectedDate)),
        row(
          l.expectedQuantity,
          r.quantity == null
              ? l.notRecorded
              : '${r.quantity} ${r.unit == 'kg' ? l.unitKg : l.unitMaund}',
        ),
        row(l.planBudget, r.budget ?? l.notRecorded),
        Text(l.noRecorded),
        OutlinedButton(
          onPressed: () => open(
            '${widget.path}/${r.id}/calendar${widget.readOnly || r.parentArchived || r.status == 'archived' || r.status == 'completed' ? '?readonly=1' : ''}',
          ),
          child: Text(l.calendarTitle),
        ),
      ]);
      if (!widget.readOnly && !r.parentArchived) {
        if (r.status != 'completed' && r.status != 'archived') {
          children.add(
            OutlinedButton(
              onPressed: vm.busy
                  ? null
                  : () => open('${widget.path}/${r.id}/edit'),
              child: Text(l.editCycle),
            ),
          );
        }
        final (action, label) = switch (r.status) {
          'planned' => ('start', l.startGrowing),
          'growing' => ('harvest-complete', l.finishHarvest),
          'completed' => ('archive', l.farmArchive),
          _ => ('', ''),
        };
        if (action.isNotEmpty) {
          children.add(
            FilledButton(
              onPressed: vm.busy ? null : () => change(action, label),
              child: Text(label),
            ),
          );
        }
      }
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(
          r == null ? l.cycleHistory : cropLabel(l, r.crop ?? l.cycleHistory),
        ),
      ),
      body: SafeArea(
        child: ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: children.length,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (_, i) => children[i],
        ),
      ),
    );
  }
}
