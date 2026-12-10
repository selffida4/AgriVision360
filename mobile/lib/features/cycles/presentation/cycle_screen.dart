import 'package:go_router/go_router.dart';

import '../../../core/ui/farm_design.dart';
import 'crop_overview.dart';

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

    final children = <Widget>[
      if (widget.id == null)
        FarmFeedback(busy: vm.busy, error: vm.error, retry: reload)
      else if (vm.error != null)
        FarmNotice(
          requestError(l, vm.error!),
          icon: Icons.cloud_off_outlined,
          action: l.retry,
          onAction: reload,
        )
      else if (vm.busy)
        const LinearProgressIndicator(),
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
      children.add(
        FarmReveal(child: CropOverview(r, key: ValueKey((r.id, r.status)))),
      );
      children.add(
        OutlinedButton.icon(
          onPressed: () => open('${widget.path}/${r.id}/expenses'),
          icon: const Icon(Icons.account_balance_wallet_outlined),
          label: Text(l.expHeading),
        ),
      );
      children.add(
        OutlinedButton.icon(
          onPressed: () => open('${widget.path}/${r.id}/harvests'),
          icon: const Icon(Icons.inventory_2_outlined),
          label: Text(l.harvestRecords),
        ),
      );
        children.add(OutlinedButton.icon(onPressed:()=>open('/sale-cycles/${r.id}'),icon:const Icon(Icons.receipt_long),label:Text(l.salesTitle)));
    }
    if(r!=null) {
      children.addAll([OutlinedButton.icon(onPressed:()=>open('/crop-reports/${r.id}/closure'),icon:const Icon(Icons.checklist),label:Text(l.closureChecklist)),
      OutlinedButton.icon(onPressed:()=>open('/crop-reports/${r.id}/summary'),icon:const Icon(Icons.bar_chart),label:Text(l.cropFinancialReport))]);
    }
    final actions = <String, String>{};
    if (r != null && !widget.readOnly && !r.parentArchived) {
      final labels = {
        'edit': l.editCycle,
        'start': l.startGrowing,
        'harvest-complete': l.finishHarvest,
        'archive': l.farmArchive,
      };
      for (final key in r.allowedActions) {
        if (labels.containsKey(key)) actions[key] = labels[key]!;
      }
    }
    final screen = Scaffold(
      appBar: widget.id == null
          ? AppBar(title: Text(l.cycleHistory))
          : farmBar(
              context,
              l.cropOverview,
              actions: [
                if (actions.isNotEmpty)
                  PopupMenuButton<String>(
                    enabled: !vm.busy,
                    onSelected: (key) {
                      if (key == 'edit') {
                        open('${widget.path}/${r!.id}/edit');
                      } else {
                        change(key, actions[key]!);
                      }
                    },
                    itemBuilder: (_) => [
                      for (final action in actions.entries)
                        PopupMenuItem(
                          value: action.key,
                          child: Text(action.value),
                        ),
                    ],
                  ),
              ],
            ),
      bottomNavigationBar: r == null
          ? null
          : FarmPrimaryAction(
              l.calendarTitle,
              icon: Icons.calendar_today_outlined,
              onPressed: () => open(
                '${widget.path}/${r.id}/calendar${widget.readOnly || r.parentArchived || r.status == 'archived' || r.status == 'completed' ? '?readonly=1' : ''}',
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
    return widget.id == null ? screen : FarmDesign(child: screen);
  }
}
