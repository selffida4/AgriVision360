import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/ui/farm_design.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/presentation/form_elements.dart';
import '../../cycles/presentation/crop_overview.dart' show groupedDecimal;
import '../models/expense.dart';
import 'expense_labels.dart';
import 'expense_view_model.dart';

String money(AppLocalizations l, String? value) => value == null
    ? l.expUnavailable
    : '${l.rupeePrefix} \u2066${groupedDecimal(value)}\u2069';
double _bar(String? value) =>
    ((double.tryParse(value ?? '') ?? 0) / 100).clamp(0.0, 1.0);

class ExpenseScreen extends StatefulWidget {
  const ExpenseScreen({
    super.key,
    required this.path,
    required this.cycle,
    this.id,
  });
  final String path;
  final int cycle;
  final int? id;
  @override
  State<ExpenseScreen> createState() => _ExpenseScreenState();
}

class _ExpenseScreenState extends State<ExpenseScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) reload();
    });
  }

  Future<bool> reload() {
    final vm = context.read<ExpenseViewModel>();
    return vm.load(
      id: widget.id,
      overview: widget.id == null,
      phase: vm.filter,
      number: vm.page?.page ?? 1,
    );
  }

  Future<void> open(String path) async {
    await context.push(path);
    if (mounted) await reload();
  }

  Future<void> confirm(ExpenseRecord row) async {
    final l = AppLocalizations.of(context),
        vm = context.read<ExpenseViewModel>();
    String draft = row.input.amount;
    final amount = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l.expConfirm),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l.expPrompt),
            TextFormField(
              initialValue: draft,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(labelText: l.expAmount),
              onChanged: (v) => draft = v.trim(),
              validator: (v) =>
                  RegExp(r'^\d{1,18}(?:\.\d{1,2})?$').hasMatch(v ?? '')
                  ? null
                  : l.invalidField,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: Text(l.farmCancel),
          ),
          FilledButton(
            onPressed: () {
              if (RegExp(r'^\d{1,18}(?:\.\d{1,2})?$').hasMatch(draft)) {
                Navigator.pop(c, draft);
              }
            },
            child: Text(l.expConfirm),
          ),
        ],
      ),
    );
    if (amount == null || !mounted) return;
    if (await vm.confirm(amount) && mounted) {
      showStatus(context, l.expUpdated);
      await reload();
    } else if (mounted && vm.error?.status == 409) {
      showStatus(
        context,
        vm.error?.code == 'share_cap' ? l.expAllocationLimit : l.staleCycle,
      );
      await reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context),
        vm = context.watch<ExpenseViewModel>(),
        p = vm.page,
        row = vm.original,
        opts = vm.options;
    final children = <Widget>[
      if (vm.busy) const LinearProgressIndicator(),
      if (vm.error != null)
        FarmNotice(
          requestError(l, vm.error!),
          icon: Icons.info_outline,
          action: l.retry,
          onAction: reload,
        ),
      if (p != null && opts != null) ...[
        DropdownButtonFormField<int>(
          isExpanded: true,
          initialValue: widget.cycle,
          decoration: InputDecoration(labelText: l.expCrop),
          items: opts.cycles
              .map(
                (c) => DropdownMenuItem(
                  value: c.id,
                  child: Text(
                    c.label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              )
              .toList(),
          onChanged: vm.busy
              ? null
              : (id) {
                  if (id != null && id != widget.cycle) {
                    final c = opts.cycles.firstWhere((v) => v.id == id);
                    open(
                      '/farm/${c.farmId}/fields/${c.fieldId}/cycles/${c.id}/expenses',
                    );
                  }
                },
        ),
        ExpenseBudgetCard(p.budget),
        Text(l.expByPhase, style: Theme.of(context).textTheme.titleLarge),
        FarmPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final entry in p.budget.phases.entries)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(expenseLabel(l, entry.key)),
                      Text(
                        money(l, entry.value),
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 6),
                      LinearProgressIndicator(
                        value: _bar(p.budget.proportions[entry.key]),
                        semanticsLabel: expenseLabel(l, entry.key),
                        backgroundColor: FieldPalette.wash,
                        color: switch (entry.key) {
                          'selling' => const Color(0xffab985d),
                          'harvest_post_harvest' => const Color(0xff7da573),
                          _ => FieldPalette.action,
                        },
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        DropdownButtonFormField<String>(
          initialValue: vm.filter ?? '',
          decoration: InputDecoration(labelText: l.expPhase),
          items: [
            DropdownMenuItem(value: '', child: Text(l.expFilter)),
            for (final phase in p.budget.phases.keys)
              DropdownMenuItem(
                value: phase,
                child: Text(expenseLabel(l, phase)),
              ),
          ],
          onChanged: vm.busy
              ? null
              : (v) => vm.load(overview: true, phase: v == '' ? null : v),
        ),
        Text(l.expExplain),
        for (final status in [
          'actual',
          'estimated',
          if (p.items.any((r) => r.input.status == 'not_incurred'))
            'not_incurred',
        ]) ...[
          Text(
            status == 'actual'
                ? l.expActual
                : status == 'estimated'
                ? l.expEstimate
                : l.resolveEstimate,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          if (!p.items.any((r) => r.input.status == status))
            Text(
              status == 'actual' && p.budget.actualCount == 0
                  ? l.expNoActual
                  : l.expEmpty,
            ),
          for (final r in p.items.where((r) => r.input.status == status))
            FarmPanel(
              child: Material(
                type: MaterialType.transparency,
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(expenseLabel(l, r.input.category)),
                  subtitle: Text(
                    [
                      '${r.input.date} · ${expenseLabel(l, r.input.phase)}',
                      if (r.shared)
                        '${l.originalExpense} · ${money(l, r.input.amount)}',
                      r.shared
                          ? '${l.cropShareAmount} · ${money(l, r.cropAmount)}'
                          : money(l, r.cropAmount),
                    ].join('\n'),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  leading: const Icon(Icons.receipt_long_outlined),
                  onTap: () {
                    final target = opts.cycles.firstWhere(
                      (c) => c.id == r.cycle,
                    );
                    open(
                      '/farm/${target.farmId}/fields/${target.fieldId}/cycles/${target.id}/expenses/${r.id}',
                    );
                  },
                  isThreeLine: true,
                  titleAlignment: ListTileTitleAlignment.top,
                  visualDensity: VisualDensity.standard,
                ),
              ),
            ),
        ],
        if (p.last > 1)
          Wrap(
            children: [
              TextButton(
                onPressed: p.page > 1 && !vm.busy
                    ? () => vm.load(
                        overview: true,
                        number: p.page - 1,
                        phase: vm.filter,
                      )
                    : null,
                child: Text(l.prevPageLabel),
              ),
              TextButton(
                onPressed: p.page < p.last && !vm.busy
                    ? () => vm.load(
                        overview: true,
                        number: p.page + 1,
                        phase: vm.filter,
                      )
                    : null,
                child: Text(l.nextPageLabel),
              ),
            ],
          ),
      ],
      if (row != null && opts != null) ...[
        FarmPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              Text(
                row.input.status == 'estimated'
                    ? l.expEstimatedOne
                    : row.input.status == 'not_incurred'
                    ? l.resolveEstimate
                    : l.expActualOne,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Text(
                money(l, row.input.amount),
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              Text(
                '${expenseLabel(l, row.input.category)} · ${expenseLabel(l, row.input.phase)}',
              ),
              Text(row.input.date),
              if (row.input.description.isNotEmpty) Text(row.input.description),
              if (row.input.activity != null)
                Text('${l.expActivity} #${row.input.activity}'),
              if (row.input.harvest != null)
                Text('${l.harvestBatch} #${row.input.harvest}'),
              if (row.input.status == 'estimated') Text(l.expExplain),
            ],
          ),
        ),
        if ((opts.editable || row.shared) && row.input.status != 'not_incurred')
          OutlinedButton.icon(
            onPressed: () => open('${widget.path}/${row.id}/shares'),
            icon: const Icon(Icons.splitscreen_outlined),
            label: Text(l.expAllocate),
          ),
        if (row.input.phase == 'selling' && row.input.status != 'not_incurred')
          OutlinedButton.icon(
            onPressed: () =>
                open('/sale-cycles/${widget.cycle}/expenses/${row.id}'),
            icon: const Icon(Icons.receipt_long),
            label: Text(l.sellingAlloc),
          ),
        if (opts.editable && row.input.status == 'estimated')
          OutlinedButton(
            onPressed: vm.busy
                ? null
                : () async {
                    String reason = '';
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (c) => StatefulBuilder(
                        builder: (c, update) => AlertDialog(
                          title: Text(l.resolveEstimate),
                          content: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(l.resolveExplain),
                              TextField(
                                decoration: InputDecoration(
                                  labelText: l.decisionReason,
                                ),
                                onChanged: (v) =>
                                    update(() => reason = v.trim()),
                              ),
                            ],
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(c, false),
                              child: Text(l.farmCancel),
                            ),
                            FilledButton(
                              onPressed: reason.isEmpty
                                  ? null
                                  : () => Navigator.pop(c, true),
                              child: Text(l.mkConfirm),
                            ),
                          ],
                        ),
                      ),
                    );
                    if (ok == true &&
                        mounted &&
                        await vm.notIncurred(reason) &&
                        context.mounted) {
                      showStatus(context, l.farmSaved);
                    }
                  },
            child: Text(l.resolveEstimate),
          ),
        if (opts.editable && row.input.status == 'estimated')
          FilledButton.icon(
            onPressed: vm.busy ? null : () => confirm(row),
            icon: const Icon(Icons.check),
            label: Text(l.expConfirm),
          ),
      ],
    ];
    final editable = widget.id == null
        ? p?.editable == true
        : opts?.editable == true &&
              row != null &&
              row.input.status != 'not_incurred';
    return Scaffold(
      appBar: farmBar(context, widget.id == null ? l.expHeading : l.expDetail),
      bottomNavigationBar: editable
          ? FarmPrimaryAction(
              widget.id == null ? l.expCreate : l.expEdit,
              icon: widget.id == null ? Icons.add : Icons.edit_outlined,
              onPressed: vm.busy
                  ? null
                  : () => open(
                      widget.id == null
                          ? '${widget.path}/new'
                          : '${widget.path}/${widget.id}/edit',
                    ),
            )
          : null,
      body: SafeArea(
        child: ListView.separated(
          padding: const EdgeInsets.all(20),
          itemCount: children.length,
          separatorBuilder: (_, _) => const SizedBox(height: 14),
          itemBuilder: (_, i) => children[i],
        ),
      ),
    );
  }
}

class ExpenseBudgetCard extends StatelessWidget {
  const ExpenseBudgetCard(this.budget, {super.key});
  final CropBudget budget;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context), b = budget;
    return FarmPanel(
      highlight: true,
      child: DefaultTextStyle(
        style: Theme.of(context).textTheme.bodyMedium!
            .copyWith(color: Colors.white, fontSize: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.account_balance_wallet_outlined,
                  color: Colors.white,
                ),
                const SizedBox(width: 8),
                Expanded(child: Text(l.expRemaining)),
              ],
            ),
            Text(
              money(l, b.remaining),
              style: Theme.of(context).textTheme.headlineMedium
                  ?.copyWith(color: Colors.white, fontWeight: FontWeight.w600),
            ),
            const Divider(color: FieldPalette.leaf),
            Text(
              '${l.expUtilization} · ${b.utilization == null ? l.expUnavailable : "${b.utilization}%"}',
            ),
            if (b.utilization != null)
              LinearProgressIndicator(
                value: _bar(b.utilization),
                color: FieldPalette.badge,
                backgroundColor: FieldPalette.leaf,
              ),
            Wrap(
              spacing: 24,
              runSpacing: 8,
              children: [
                Text('${l.expPlanned}\n${money(l, b.planned)}'),
                Text('${l.expSpent}\n${money(l, b.spent)}'),
              ],
            ),
            if (b.remaining?.startsWith('-') == true)
              Text('${l.expOverrun} · ${money(l, b.overrun)}'),
            if (b.actualCount == 0) Text(l.expNoActual),
          ],
        ),
      ),
    );
  }
}
