import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/ui/farm_design.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/presentation/form_elements.dart';
import '../../expenses/presentation/expense_labels.dart';
import '../../expenses/presentation/expense_screen.dart' show money;
import '../../marketplace/presentation/market_labels.dart';
import '../../marketplace/presentation/offer_screens.dart' show confirmOffer;
import '../data/sale_repository.dart';
import 'sale_view_model.dart';

class SaleScreen extends StatefulWidget {
  const SaleScreen({
    this.cycle,
    this.sale,
    this.expense,
    this.offer,
    this.create = false,
    this.correcting = false,
    super.key,
  });
  final int? cycle, sale, expense, offer;
  final bool create;
  final bool correcting;
  @override
  State<SaleScreen> createState() => _SaleState();
}

class _BatchDraft {
  int? id;
  String qty = '', unit = 'kg';
}

class _CostDraft {
  int? id;
  String amount = '';
}

class _SaleState extends State<SaleScreen> {
  final form = GlobalKey<FormState>();
  final batches = [_BatchDraft()], costs = <_CostDraft>[];
  final amounts = <int, String>{};
  String buyer = '', qty = '', unit = 'kg', price = '', basis = 'per_kg';
  late String date = DateTime.now().toIso8601String().substring(0, 10);
  late int? offer = widget.offer;
  int? listing;
  bool complete = false;
  String reason = '', missing = '';
  final identified = <int>{};
  SaleRecord? original;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) load();
    });
  }

  Future<void> load() async {
    final vm = context.read<SaleViewModel>();
    if (widget.expense != null) {
      await vm.loadCosts(widget.cycle!, widget.expense!);
    } else if (widget.correcting) {
      if (!await vm.loadDetail(widget.sale!) || !mounted) return;
      final record = vm.detail!;
      if (original != null &&
          reason.isNotEmpty &&
          original!.version != record.version) {
        // Keep the draft tied to its original version. Reopen to review a competing correction.
        return;
      }
      original = record;
      buyer = record.buyer;
      date = record.date;
      qty = record.quantity;
      unit = record.unit;
      price = record.price!;
      basis = record.basis!;
      offer = record.offer;
      missing = record.missing;
      identified
        ..clear()
        ..addAll(record.identified.map((e) => e.id));
      batches
        ..clear()
        ..addAll(
          record.batches.map(
            (b) => _BatchDraft()
              ..id = b.id
              ..qty = b.quantity
              ..unit = b.unit,
          ),
        );
      costs
        ..clear()
        ..addAll(
          record.costs.map(
            (e) => _CostDraft()
              ..id = e.id
              ..amount = e.amount,
          ),
        );
      await vm.load(record.cycle!, 1, correcting: record.id);
    } else if (widget.sale != null) {
      await vm.loadDetail(widget.sale!);
    } else if (widget.cycle != null) {
      await vm.load(widget.cycle!, vm.page);
    } else {
      await vm.loadCycles();
    }
  }

  Future<void> open(String path) async {
    await context.push(path);
    if (mounted) await load();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context),
        vm = context.watch<SaleViewModel>(),
        o = vm.options,
        s = vm.detail,
        c = vm.state;
    final locked = vm.busy || vm.unknown;
    final agreement = o?.offers.where((r) => r.id == offer).firstOrNull;
    Widget selector<T>(
      String key,
      String label,
      T? val,
      Map<T, String> choices,
      ValueChanged<T?> change, {
      bool required = true,
    }) => DropdownButtonFormField<T>(
      key: ValueKey(key),
      initialValue: choices.containsKey(val) ? val : null,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        errorText: vm.error?.fields.containsKey(key) == true
            ? l.marketInvalid
            : null,
      ),
      items: [
        for (final e in choices.entries)
          DropdownMenuItem(
            value: e.key,
            child: Text(e.value, overflow: TextOverflow.ellipsis),
          ),
      ],
      validator: (v) => required && v == null ? l.requiredField : null,
      onChanged: locked ? null : change,
    );
    Widget input(
      String key,
      String label,
      String initial,
      ValueChanged<String> change, {
      bool numeric = true,
      bool optional = false,
      String? serverKey,
    }) => TextFormField(
      key: ValueKey(key),
      initialValue: initial,
      enabled: !locked,
      decoration: InputDecoration(
        labelText: label,
        errorText: vm.error?.fields.containsKey(serverKey ?? key) == true
            ? l.marketInvalid
            : null,
      ),
      keyboardType: numeric
          ? const TextInputType.numberWithOptions(decimal: true)
          : null,
      validator: (v) =>
          !optional && (v ?? '').trim().isEmpty ? l.requiredField : null,
      onChanged: (v) => change(v.trim()),
    );
    final units = {
          for (final k in ['kg', 'maund']) k: marketLabel(l, k),
        },
        prices = {
          for (final k in ['per_kg', 'per_maund']) k: marketLabel(l, k),
        };
    final widgets = <Widget>[
      if (vm.busy) const LinearProgressIndicator(),
      if (vm.error != null)
        FarmNotice(
          vm.unknown
              ? l.saleUnconfirmed
              : widget.correcting && vm.error!.status == 409
              ? l.saleStale
              : requestError(l, vm.error!),
          icon: Icons.info_outline,
          action: vm.unknown ? null : l.retry,
          onAction: vm.unknown ? null : load,
        ),
    ];
    if (widget.expense != null && c != null) {
      widgets.addAll([
        _Summary(
          l.originalExpense,
          money(l, c.original),
          expenseLabel(l, c.category),
        ),
        Text(c.status == 'actual' ? l.expActualOne : l.expEstimatedOne),
        Text('${l.cropShareCap} · ${money(l, c.cap)}'),
        Text('${l.unallocated} · ${money(l, c.unallocated)}'),
        for (final r in c.sales)
          input(
            'rows.${r.id}.amount_pkr',
            '#${r.id} · ${r.buyer}',
            amounts[r.id] ?? r.amount ?? '',
            (v) => amounts[r.id] = v,
            optional: true,
            serverKey: vm.allocationErrorKey(r.id),
          ),
        Text('${l.saleCostTotal} · ${money(l, c.allocated)}'),
        _Summary(l.saleCostLeft, money(l, c.available), l.cropShareCap),
        FilledButton(
          onPressed: c.status != 'actual' || locked
              ? null
              : () async {
                  final submitted = <CostLine>[];
                  for (final r in c.sales) {
                    final v = amounts[r.id] ?? r.amount ?? '';
                    if (v.isNotEmpty) submitted.add((id: r.id, amount: v));
                  }
                  if (await vm.saveCosts(
                        widget.cycle!,
                        widget.expense!,
                        submitted,
                      ) &&
                      context.mounted) {
                    amounts.clear();
                    showStatus(context, l.farmSaved);
                  }
                },
          child: Text(l.save),
        ),
      ]);
    } else if (!widget.correcting && widget.sale != null && s != null) {
      widgets.addAll([
        _Summary(l.saleNet, money(l, s.net), l.saleCostNote),
        FarmPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              if (s.crop != null)
                Text(s.crop!, style: Theme.of(context).textTheme.titleLarge),
              Text('${l.saleBuyer} · ${s.buyer}'),
              Text('${l.saleDate} · ${s.date}'),
              Text(
                '${l.soldQuantity} · ${s.quantity} ${marketLabel(l, s.unit)}',
              ),
              Text(
                '${l.achievedPrice} · ${money(l, s.price)} ${marketLabel(l, s.basis!)}',
              ),
            ],
          ),
        ),
        FarmPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              Text('${l.saleRevenue} · ${money(l, s.gross)}'),
              Text('${l.actualCosts} · ${money(l, s.allocated)}'),
            ],
          ),
        ),
        if (!s.complete) FarmNotice(l.costIncomplete, icon: Icons.info_outline),
        if (s.history.isNotEmpty) Text(l.correctionsTitle),
        for (final h in s.history) Text('${h.at} · ${h.reason}'),
        if (s.missing.isNotEmpty) Text('${l.missingSaleCosts} · ${s.missing}'),
        for (final e in s.identified.where((e) => !e.resolved))
          Text(
            '#${e.id} · ${expenseLabel(l, e.category)} · ${e.status == "estimated" ? l.expEstimatedOne : l.linkCost}',
          ),
        if (s.confirmedAt != null)
          Text('${l.saleCostsConfirmed} · ${s.confirmedAt}'),
        if (s.editable) ...[
          OutlinedButton(
            onPressed: vm.busy ? null : () => open('/sales/${s.id}/correct'),
            child: Text(l.correctSale),
          ),
          if (!s.complete)
            FilledButton(
              onPressed:
                  vm.busy ||
                      s.missing.isNotEmpty ||
                      s.identified.any((e) => !e.resolved)
                  ? null
                  : () async {
                      if (await confirmOffer(
                            context,
                            l.confirmSaleCosts,
                            l.costComplete,
                          ) &&
                          context.mounted &&
                          await vm.confirmCosts() &&
                          context.mounted) {
                        showStatus(context, l.saleCostsConfirmed);
                      }
                    },
              child: Text(l.confirmSaleCosts),
            ),
        ],
        Text(l.saleBatches),
        for (final b in s.batches)
          ListTile(
            title: Text('${l.harvestBatch} ${b.id}'),
            trailing: Text('${b.quantity} ${marketLabel(l, b.unit)}'),
          ),
        if (s.offer != null)
          TextButton(
            onPressed: () => open('/offers/${s.offer}'),
            child: Text('${l.linkedOffer} #${s.offer}'),
          ),
        for (final e in s.costs)
          ListTile(
            title: Text('${l.sellingAlloc} #${e.id}'),
            subtitle: Text(money(l, e.amount)),
            onTap: () => open('/sale-cycles/${s.cycle}/expenses/${e.id}'),
          ),
      ]);
    } else if ((widget.create || widget.correcting) && o != null) {
      widgets.addAll([
        Text(o.crop, style: Theme.of(context).textTheme.headlineSmall),
        if (widget.correcting)
          input(
            'reason',
            l.saleCorrectionReason,
            reason,
            (v) => reason = v,
            numeric: false,
          ),
        if (!widget.correcting)
          selector(
            'offer_id',
            l.linkedOffer,
            offer ?? 0,
            {
              0: l.externalSale,
              for (final r in o.offers) r.id: '#${r.id} · ${r.kg} ${l.unitKg}',
            },
            (v) => setState(() {
              offer = v == 0 ? null : v;
              listing = null;
            }),
          ),
        if (offer == null && !widget.correcting)
          selector('listing_id', l.mkListingId, listing ?? 0, {
            0: l.expNone,
            for (final id in o.listings) id: '#$id',
          }, (v) => setState(() => listing = v == 0 ? null : v)),
        input('buyer', l.saleBuyer, buyer, (v) => buyer = v, numeric: false),
        OutlinedButton(
          onPressed: locked
              ? null
              : () async {
                  final d = await showDatePicker(
                    context: context,
                    initialDate: DateTime.parse(date),
                    firstDate: DateTime(1900),
                    lastDate: DateTime.now(),
                  );
                  if (d != null) {
                    setState(() => date = d.toIso8601String().substring(0, 10));
                  }
                },
          child: Text('${l.saleDate} · $date'),
        ),
        input('quantity', l.soldQuantity, qty, (v) {
          qty = v;
          setState(() => vm.gross = null);
        }),
        selector(
          'unit',
          l.soldQuantity,
          unit,
          units,
          (v) => setState(() {
            unit = v!;
            vm.gross = null;
          }),
        ),
        input('price_pkr', l.achievedPrice, price, (v) {
          price = v;
          setState(() => vm.gross = null);
        }),
        selector(
          'price_basis',
          l.marketBilling,
          basis,
          prices,
          (v) => setState(() {
            basis = v!;
            vm.gross = null;
          }),
        ),
        Text(l.saleBatches, style: Theme.of(context).textTheme.titleLarge),
        for (final (i, b) in batches.indexed)
          KeyedSubtree(
            key: ObjectKey(b),
            child: FarmPanel(
              child: Column(
                spacing: 8,
                children: [
                  selector('batches.$i.harvest_id', l.harvestBatch, b.id, {
                    for (final r in o.batches)
                      r.id:
                          '#${r.id} · ${r.remaining} ${l.unitKg}${agreement?.batch == r.id ? ' + ${agreement!.kg} ${l.unitKg} (${l.mkReserve})' : ''}',
                  }, (v) => setState(() => b.id = v)),
                  input(
                    'batches.$i.quantity',
                    l.soldQuantity,
                    b.qty,
                    (v) => setState(() {
                      b.qty = v;
                      vm.gross = null;
                    }),
                  ),
                  selector(
                    'batches.$i.unit',
                    l.soldQuantity,
                    b.unit,
                    units,
                    (v) => setState(() {
                      b.unit = v!;
                      vm.gross = null;
                    }),
                  ),
                  if (batches.length > 1)
                    IconButton(
                      onPressed: locked
                          ? null
                          : () => setState(() {
                              batches.remove(b);
                              vm.gross = null;
                            }),
                      icon: const Icon(Icons.remove_circle_outline),
                      tooltip: l.removeRow,
                    ),
                ],
              ),
            ),
          ),
        if (vm.error?.fields.containsKey('batches') == true)
          Text(l.saleBatchMismatch),
        TextButton.icon(
          onPressed: locked
              ? null
              : () => setState(() {
                  batches.add(_BatchDraft());
                  vm.gross = null;
                }),
          icon: const Icon(Icons.add),
          label: Text(l.addBatch),
        ),
        Text(l.actualCosts, style: Theme.of(context).textTheme.titleLarge),
        for (final (i, e) in costs.indexed)
          KeyedSubtree(
            key: ObjectKey(e),
            child: FarmPanel(
              child: Column(
                children: [
                  selector('costs.$i.expense_id', l.linkCost, e.id, {
                    for (final r in o.costs.where((r) => r.status == 'actual'))
                      r.id:
                          '#${r.id} · ${expenseLabel(l, r.category)} · ${money(l, r.available)}',
                  }, (v) => setState(() => e.id = v)),
                  input(
                    'costs.$i.amount_pkr',
                    l.expAmount,
                    e.amount,
                    (v) => e.amount = v,
                  ),
                  IconButton(
                    onPressed: locked
                        ? null
                        : () => setState(() => costs.remove(e)),
                    icon: const Icon(Icons.remove_circle_outline),
                    tooltip: l.removeRow,
                  ),
                ],
              ),
            ),
          ),
        if (o.costs.any((r) => r.status == 'actual'))
          TextButton(
            onPressed: locked
                ? null
                : () => setState(() => costs.add(_CostDraft())),
            child: Text(l.linkCost),
          ),
        input(
          'missing_costs',
          l.missingSaleCosts,
          missing,
          (v) => setState(() {
            missing = v;
            if (v.isNotEmpty) complete = false;
          }),
          numeric: false,
          optional: true,
        ),
        for (final r in o.costs.where(
          (r) => r.status == 'estimated' || identified.contains(r.id),
        ))
          CheckboxListTile(
            value: identified.contains(r.id),
            title: Text(
              '${l.saleCostApplies} · ${expenseLabel(l, r.category)} · ${money(l, r.cap)}',
            ),
            subtitle: Text(
              r.status == 'estimated' ? l.expEstimatedOne : l.expActualOne,
            ),
            onChanged: locked
                ? null
                : (yes) => setState(() {
                    if (yes == true) {
                      identified.add(r.id);
                      complete = false;
                    } else {
                      identified.remove(r.id);
                    }
                  }),
          ),
        if (!widget.correcting)
          CheckboxListTile(
            value: complete,
            onChanged: locked || missing.isNotEmpty || identified.isNotEmpty
                ? null
                : (v) => setState(() => complete = v!),
            title: Text(l.costComplete),
          ),
        if (!complete) Text(l.costIncomplete),
        OutlinedButton(
          onPressed: locked
              ? null
              : () => vm.preview(
                  widget.cycle ?? original!.cycle!,
                  qty,
                  unit,
                  price,
                  basis,
                  [
                    for (final b in batches)
                      (id: b.id ?? 0, quantity: b.qty, unit: b.unit),
                  ],
                ),
          child: Text(l.grossPreview),
        ),
        if (vm.gross != null)
          _Summary(
            l.grossPreview,
            money(l, vm.gross),
            '${l.saleBatches} · ${vm.previewAllocated} / ${vm.previewSold} ${l.unitKg}',
          ),
        FilledButton(
          onPressed: vm.busy || !o.editable
              ? null
              : () async {
                  if (!vm.unknown &&
                      (!form.currentState!.validate() ||
                          !await confirmOffer(
                            context,
                            widget.correcting ? l.correctSale : l.confirmSale,
                            widget.correcting
                                ? l.confirmCorrection
                                : l.confirmSaleMessage,
                          ))) {
                    return;
                  }
                  if (!context.mounted) return;
                  final draft = vm.pending != null && vm.unknown
                      ? vm.pending!
                      : (
                          buyer: buyer,
                          date: date,
                          quantity: qty,
                          unit: unit,
                          price: price,
                          basis: basis,
                          offer: offer,
                          listing: listing,
                          complete: complete,
                          batches: [
                            for (final b in batches)
                              (id: b.id!, quantity: b.qty, unit: b.unit),
                          ],
                          costs: [
                            for (final e in costs)
                              (id: e.id!, amount: e.amount),
                          ],
                        );
                  if (widget.correcting) {
                    if (await vm.correct(
                          original!,
                          draft,
                          reason,
                          missing,
                          identified.toList(),
                        ) &&
                        context.mounted) {
                      showStatus(context, l.saleCorrected);
                      context.pop(true);
                    }
                    return;
                  }
                  if (await vm.record(
                        widget.cycle!,
                        draft,
                        missingNote: missing,
                        identifiedIds: identified.toList(),
                      ) &&
                      context.mounted) {
                    context.replace('/sales/${vm.detail!.id}');
                  }
                },
          child: Text(
            vm.unknown
                ? l.retry
                : widget.correcting
                ? l.correctSale
                : l.confirmSale,
          ),
        ),
      ]);
    } else if (widget.cycle != null && o != null) {
      widgets.addAll([
        Text(o.crop, style: Theme.of(context).textTheme.headlineSmall),
        if (o.editable)
          FilledButton.icon(
            onPressed: () => open('/sale-cycles/${widget.cycle}/new'),
            icon: const Icon(Icons.add),
            label: Text(l.recordSale),
          ),
        if (vm.rows.isEmpty) Text(l.noSales),
        for (final row in vm.rows)
          Card(
            child: ListTile(
              title: Text(row.buyer),
              subtitle: Text(
                '${row.date} · ${row.quantity} ${marketLabel(l, row.unit)}',
              ),
              trailing: Text(money(l, row.gross)),
              onTap: () => open('/sales/${row.id}'),
            ),
          ),
        Wrap(
          children: [
            if (vm.page > 1)
              TextButton(
                onPressed: () => vm.load(widget.cycle!, vm.page - 1),
                child: Text(l.marketPrevious),
              ),
            if (vm.page < vm.last)
              TextButton(
                onPressed: () => vm.load(widget.cycle!, vm.page + 1),
                child: Text(l.marketNext),
              ),
          ],
        ),
        Text(l.saleCostsHeader),
        for (final e in o.costs)
          ListTile(
            title: Text(expenseLabel(l, e.category)),
            subtitle: Text(
              e.status == 'actual' ? l.expActualOne : l.expEstimatedOne,
            ),
            trailing: Text(money(l, e.cap)),
            onTap: () => open('/sale-cycles/${widget.cycle}/expenses/${e.id}'),
          ),
      ]);
    } else if (widget.cycle == null && widget.sale == null) {
      widgets.addAll([
        Text(l.saleChooseCycle),
        for (final c in vm.cycles)
          ListTile(
            title: Text(c.label),
            onTap: () => open('/sale-cycles/${c.id}'),
          ),
      ]);
    }
    return PopScope(
      canPop: !vm.unknown && !vm.busy,
      child: Scaffold(
        appBar: farmBar(
          context,
          widget.expense != null
              ? l.sellingAlloc
              : widget.correcting
              ? l.correctSale
              : widget.create
              ? l.recordSale
              : widget.sale != null
              ? l.saleDetails
              : l.salesTitle,
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 14,
                children: widgets,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary(this.label, this.value, this.note);
  final String label, value, note;
  @override
  Widget build(BuildContext c) => FarmPanel(
    highlight: true,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final item in [
          (label, Theme.of(c).textTheme.titleMedium),
          (value, Theme.of(c).textTheme.headlineMedium),
          (note, Theme.of(c).textTheme.bodySmall),
        ])
          Text(item.$1, style: item.$2?.copyWith(color: Colors.white)),
      ],
    ),
  );
}
