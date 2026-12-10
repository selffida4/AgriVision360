import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/ui/farm_design.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/presentation/form_elements.dart';
import '../../cycles/presentation/crop_overview.dart' show groupedDecimal;
import '../../cycles/presentation/cycle_screen.dart' show cropLabel;
import '../models/harvest.dart';
import 'harvest_view_model.dart';

class HarvestScreen extends StatefulWidget {
  const HarvestScreen({super.key, required this.path, this.id});
  final String path;
  final int? id;
  @override
  State<HarvestScreen> createState() => _HarvestScreenState();
}

class _HarvestScreenState extends State<HarvestScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) reload();
    });
  }

  Future<bool> reload() {
    final vm = context.read<HarvestViewModel>();
    return vm.load(id: widget.id, page: vm.overview?.page ?? 1);
  }

  Future<void> open(String suffix) async {
    await context.push('${widget.path}/$suffix');
    if (mounted) await reload();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<HarvestViewModel>(),
        l = AppLocalizations.of(context),
        page = vm.overview,
        d = vm.detail;
    final crop = page?.crop ?? d?.crop;
    final balance = page?.balance ?? d?.batch.balance;
    final editable = page?.editable ?? d?.editable ?? false;
    String date(String iso) =>
        DateFormat.yMMMd(l.localeName).format(DateTime.parse(iso));
    String quantity(HarvestBatch b) =>
        '\u2066${groupedDecimal(b.quantity)}\u2069 ${b.unit == "kg" ? l.unitKg : l.unitMaund}';
    final rows = <Widget>[
      if (crop != null)
        Text(
          cropLabel(l, crop),
          style: Theme.of(context).textTheme.titleMedium,
        ),
      if (vm.busy) const LinearProgressIndicator(),
      if (vm.error != null)
        FarmNotice(
          requestError(l, vm.error!),
          icon: Icons.cloud_off_outlined,
          action: l.retry,
          onAction: reload,
        ),
      if (balance != null) HarvestSummary(balance),
      if (page != null) ...[
        Text(l.harvestBatches, style: Theme.of(context).textTheme.titleLarge),
        if (page.items.isEmpty)
          FarmNotice(l.noHarvestBatches, icon: Icons.inventory_2_outlined),
        for (final b in page.items)
          FarmPanel(
            child: Material(
              type: MaterialType.transparency,
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(
                  Icons.inventory_2_outlined,
                  color: FieldPalette.action,
                ),
                title: Text('${l.harvestBatch} ${b.id}'),
                subtitle: Text('${date(b.date)}\n${quantity(b)}'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => open('${b.id}'),
              ),
            ),
          ),
        if (page.last > 1)
          Wrap(
            children: [
              TextButton(
                onPressed: !vm.busy && page.page > 1
                    ? () => vm.load(page: page.page - 1)
                    : null,
                child: Text(l.prevPageLabel),
              ),
              TextButton(
                onPressed: !vm.busy && page.page < page.last
                    ? () => vm.load(page: page.page + 1)
                    : null,
                child: Text(l.nextPageLabel),
              ),
            ],
          ),
      ],
      if (d != null) ...[
        OutlinedButton.icon(
          onPressed: () => open('${d.batch.id}/losses'),
          icon: const Icon(Icons.history),
          label: Text(l.lossRecords),
        ),
        FarmPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${l.harvestBatch} ${d.batch.id}',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              Text(date(d.batch.date)),
              Text(l.originalEntry(quantity(d.batch))),
              Text('${l.harvestGrade} · ${d.batch.grade ?? l.notRecorded}'),
              Text('${l.harvestNotes} · ${d.batch.notes ?? l.notRecorded}'),
            ],
          ),
        ),
        if (d.history.isNotEmpty)
          FarmPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l.correctionsTitle),
                for (final revision in d.history)
                  Text(
                    '${date(revision.at)} · ${revision.before} → ${revision.after} ${l.unitKg}',
                  ),
              ],
            ),
          ),
      ],
    ];
    return Scaffold(
      appBar: farmBar(
        context,
        widget.id == null ? l.harvestRecords : l.harvestBatch,
      ),
      body: SafeArea(
        child: ListView.separated(
          padding: const EdgeInsets.all(20),
          itemCount: rows.length,
          separatorBuilder: (_, _) => const SizedBox(height: 14),
          itemBuilder: (_, i) => rows[i],
        ),
      ),
      bottomNavigationBar: editable
          ? FarmPrimaryAction(
              widget.id == null ? l.recordHarvest : l.correctHarvest,
              icon: widget.id == null ? Icons.add : Icons.edit_outlined,
              onPressed: vm.busy
                  ? null
                  : () => open(widget.id == null ? 'new' : '${widget.id}/edit'),
            )
          : null,
    );
  }
}

class HarvestSummary extends StatelessWidget {
  const HarvestSummary(this.balance, {super.key});
  final HarvestBalance balance;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context), theme = Theme.of(context).textTheme;
    return FarmPanel(
      highlight: true,
      child: DefaultTextStyle(
        style: theme.bodyMedium!.copyWith(color: Colors.white, fontSize: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.inventory_2_outlined, color: Colors.white),
                const SizedBox(width: 10),
                Expanded(child: Text(l.remainingQuantity)),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              '\u2066${groupedDecimal(balance.remainingMaund)}\u2069 ${l.unitMaund}',
              style: theme.headlineMedium?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              '\u2066${groupedDecimal(balance.remainingKg)}\u2069 ${l.unitKg}',
            ),
            const Divider(color: FieldPalette.leaf, height: 24),
            Text(
              '${l.recordedHarvest} · \u2066${groupedDecimal(balance.harvestedKg)}\u2069 ${l.unitKg}',
            ),
            if (balance.lossKg != null)
              Text('${l.recordedLosses} · ${balance.lossKg} ${l.unitKg}'),
            if (balance.soldKg != null)
              Text('${l.soldQuantity} · ${balance.soldKg} ${l.unitKg}'),
            if (balance.reservedKg != null)
              Text('${l.mkReserve} · ${balance.reservedKg} ${l.unitKg}'),
            const SizedBox(height: 8),
            Text(
              l.soldStockNotice,
              style: const TextStyle(color: FieldPalette.badge, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}
