import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/ui/farm_design.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/presentation/form_elements.dart';
import '../../cycles/presentation/cycle_screen.dart' show cycleStatus;
import '../../expenses/presentation/expense_labels.dart';
import '../../expenses/presentation/expense_screen.dart' show money;
import 'report_view_model.dart';
import '../data/report_repository.dart';
import '../data/report_print.dart';

class ReportScreen extends StatefulWidget {
  const ReportScreen(this.cycle, {this.checklist = false, super.key});
  final int cycle;
  final bool checklist;
  @override
  State<ReportScreen> createState() => _ReportState();
}

class _ReportState extends State<ReportScreen> {
  late int cycle = widget.cycle;
  String? season;
  String kind = 'finance';
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) load();
    });
  }

  Future<void> load() => context.read<ReportViewModel>().load(
    cycle,
    season: season,
    checklist: widget.checklist,
  );
  Future<void> open(String path) async {
    await context.push(path);
    if (mounted) await load();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context),
        vm = context.watch<ReportViewModel>(),
        d = vm.data,
        c = vm.readiness;
    final kinds = {
      'finance': l.cropFinancialReport,
      'budget': l.budget,
      'expense': l.expActual,
      'quantity': l.soldQuantityReport,
    };
    final groups = d == null ? <ReportGroup>[] : reportGroups(l, d, kind);
    return Scaffold(
      appBar: farmBar(
        context,
        widget.checklist ? l.closureChecklist : l.cropFinancialReport,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (vm.loading) const LinearProgressIndicator(),
          if (vm.error != null)
            FarmNotice(
              requestError(l, vm.error!),
              icon: Icons.info_outline,
              action: l.retry,
              onAction: load,
            ),
          if (!widget.checklist && vm.choices.isNotEmpty) ...[
            DropdownButtonFormField<String>(
              initialValue: season == null ? 'c$cycle' : 's$season',
              isExpanded: true,
              items: [
                for (final r in vm.choices)
                  DropdownMenuItem(
                    value: 'c${r.id}',
                    child: Text(r.label, overflow: TextOverflow.ellipsis),
                  ),
                for (final s
                    in vm.choices
                        .map((r) => r.season)
                        .whereType<String>()
                        .toSet())
                  DropdownMenuItem(
                    value: 's$s',
                    child: Text('${l.reportSeason} · $s'),
                  ),
              ],
              onChanged: vm.loading
                  ? null
                  : (v) {
                      if (v == null) return;
                      setState(() {
                        season = v.startsWith('s') ? v.substring(1) : null;
                        if (season == null) cycle = int.parse(v.substring(1));
                      });
                      load();
                    },
            ),
            DropdownButtonFormField<String>(
              initialValue: kind,
              items: [
                for (final e in kinds.entries)
                  DropdownMenuItem(value: e.key, child: Text(e.value)),
              ],
              onChanged: (v) {
                if (v != null) setState(() => kind = v);
              },
            ),
          ],
          if (d != null && vm.error == null && !vm.loading) ...[
            Text(d.title, style: Theme.of(context).textTheme.titleLarge),
            if (widget.checklist && c != null) ...[
              ListTile(
                leading: Icon(
                  c.harvested
                      ? Icons.check_circle_outline
                      : Icons.pending_outlined,
                ),
                title: Text(l.harvestCompleteCheck),
              ),
              for (final id in c.listings)
                ListTile(
                  title: Text('${l.blockingListing} #$id'),
                  onTap: () => open('/marketplace/listing/$id'),
                ),
              for (final id in c.offers)
                ListTile(
                  title: Text('${l.blockingOffer} #$id'),
                  onTap: () => open('/offers/$id'),
                ),
              Text('${l.unsoldRecorded} · ${d.unsold} ${l.unitKg}'),
            ],
            for (final group in groups)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: FarmPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 8,
                    children: [
                      Text(
                        group.title,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      for (final row in group.rows) ...[
                        Text('${row.label} · ${row.value}'),
                        if (row.fraction != null)
                          LinearProgressIndicator(
                            value: row.fraction,
                            backgroundColor: FieldPalette.wash,
                            color: FieldPalette.action,
                          ),
                      ],
                    ],
                  ),
                ),
              ),
            if (!widget.checklist)
              FilledButton.icon(
                icon: const Icon(Icons.print_outlined),
                label: Text(l.reportPrintPreview),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ReportPreview(
                      title:
                          '${d.scope.isEmpty ? d.title : d.scope} · ${kinds[kind]}',
                      groups: groups,
                    ),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

List<ReportGroup> reportGroups(
  AppLocalizations l,
  CropReportData r,
  String kind,
) {
  ReportLine line(String label, String value) =>
      (label: label, value: value, fraction: null);
  ReportGroup chart(String title, Map<String, String?> entries, bool currency) {
    final numbers = entries.values.whereType<String>().map(double.parse);
    final max = numbers.fold<double>(0, (a, b) => a > b ? a : b);
    return (
      title: title,
      rows: [
        for (final e in entries.entries)
          (
            label: e.key,
            value: e.value == null
                ? l.notRecorded
                : currency
                ? money(l, e.value)
                : '${e.value} ${l.unitKg}',
            fraction: e.value == null
                ? null
                : max == 0
                ? 0.0
                : double.parse(e.value!) / max,
          ),
      ],
    );
  }

  return [
    if (kind == 'finance')
      (
        title: r.isFinal ? l.finalCropProfit : l.cropResultToDate,
        rows: [
          line(l.saleRevenue, money(l, r.revenue)),
          line(l.saleNet, money(l, r.net)),
          line(l.actualCosts, money(l, r.allocated)),
          line(l.expSpent, money(l, r.spent)),
          line(
            r.isFinal ? l.finalCropProfit : l.cropResultToDate,
            money(l, r.result),
          ),
        ],
      ),
    if (kind == 'finance' || kind == 'expense')
      chart(l.expByPhase, {
        for (final e in r.phases.entries) expenseLabel(l, e.key): e.value,
      }, true),
    if (kind == 'finance' || kind == 'budget')
      chart(l.budget, {l.expPlanned: r.planned, l.expSpent: r.spent}, true),
    if (kind == 'finance' || kind == 'budget')
      (
        title: l.expRemaining,
        rows: [
          line(l.expRemaining, money(l, r.remaining)),
          if (r.missingBudgets > 0) line(l.missingPlans, '${r.missingBudgets}'),
          line(l.expOverrun, money(l, r.overrun)),
          line(
            l.expUtilization,
            r.utilization == null ? l.notRecorded : '${r.utilization}%',
          ),
        ],
      ),
    if (kind == 'finance' || kind == 'quantity')
      chart(l.soldQuantityReport, {
        l.recordedHarvest: r.stock['harvested_kg'],
        l.soldQuantity: r.stock['sold_kg'],
        l.remainingQuantity: r.stock['remaining_kg'],
      }, false),
    if (kind == 'finance' || kind == 'quantity')
      (
        title: l.unsoldRecorded,
        rows: [
          line(l.unsoldRecorded, '${r.unsold} ${l.unitKg}'),
          line(l.recordedLosses, '${r.stock['loss_kg']} ${l.unitKg}'),
          line(l.mkReserve, '${r.stock['reserved_kg']} ${l.unitKg}'),
          if (r.variance != null) ...[
            line(
              l.expectedQuantity,
              '${r.variance!['expected_kg']} ${l.unitKg}',
            ),
            line(
              l.harvestDifference,
              '${r.variance!['difference_kg']} ${l.unitKg}',
            ),
          ],
        ],
      ),
    if (r.cycles.isNotEmpty)
      (
        title: l.cycleHistory,
        rows: [
          for (final c in r.cycles) line(c.name, cycleStatus(l, c.status)),
        ],
      ),
    (
      title: l.reportBasis,
      rows: [
        line(l.reportBasis, l.reportLimitations),
        if (r.actualCount == 0) line(l.expActual, l.expNoActual),
        if (r.harvestCount == 0) line(l.recordedHarvest, l.noHarvestBatches),
        for (final s in r.shared)
          line(
            '${l.originalExpense} #${s.id}',
            '${money(l, s.original)} · ${l.unallocated}: ${money(l, s.unallocated)}',
          ),
        for (final e in r.estimates)
          line(l.expEstimatedOne, '${l.rupeePrefix} $e'),
        if (r.seasonEstimate != null)
          line(l.expEstimatedOne, money(l, r.seasonEstimate)),
        for (final id in r.incompleteSales)
          line('${l.saleDetails} #$id', l.costIncomplete),
      ],
    ),
  ];
}
