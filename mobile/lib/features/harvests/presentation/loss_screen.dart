import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/ui/farm_design.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/presentation/form_elements.dart';
import '../models/harvest.dart';
import 'harvest_screen.dart';
import 'harvest_view_model.dart';

class LossScreen extends StatefulWidget {
  const LossScreen({super.key, required this.batch});
  final int batch;
  @override
  State<LossScreen> createState() => _LossScreenState();
}

class _LossScreenState extends State<LossScreen> {
  final quantity = TextEditingController(),
      details = TextEditingController(),
      date = TextEditingController();
  RecordedLoss? selected;
  String unit = 'kg';
  String? localError;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) reload();
    });
  }

  @override
  void dispose() {
    quantity.dispose();
    details.dispose();
    date.dispose();
    super.dispose();
  }

  Future<bool> reload() =>
      context.read<HarvestViewModel>().loadLosses(widget.batch);
  void select(RecordedLoss? row) {
    setState(() {
      selected = row;
      unit = row?.input.unit ?? 'kg';
      date.text = row?.input.date ?? '';
      quantity.text = row?.input.quantity ?? '';
      details.text = row?.input.details ?? '';
      localError = null;
    });
  }

  Future<void> write({RecordedLoss? reversal}) async {
    final vm = context.read<HarvestViewModel>(),
        l = AppLocalizations.of(context);
    if (reversal == null &&
        (date.text.isEmpty || quantity.text.trim().isEmpty)) {
      setState(() => localError = l.requiredField);
      return;
    }
    final row = reversal ?? selected;
    if (row != null) {
      final yes = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(reversal == null ? l.correctLoss : l.reverseLoss),
          content: Text(
            reversal == null ? l.confirmCorrection : l.reverseLossPrompt,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text(l.farmCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(reversal == null ? l.farmSave : l.reverseLoss),
            ),
          ],
        ),
      );
      if (yes != true || !mounted) return;
    }
    final input = (
      date: date.text,
      quantity: quantity.text.trim(),
      unit: unit,
      details: details.text,
    );
    final ok = await vm.writeLoss(
      widget.batch,
      input,
      row,
      reverse: reversal != null,
    );
    if (!mounted) return;
    if (ok) {
      select(null);
      showStatus(context, reversal == null ? l.farmSaved : l.lossRestored);
      await reload();
    } else if (vm.error?.status == 409) {
      final msg = vm.error?.code == 'insufficient_stock'
          ? l.lossTooLarge
          : l.staleCycle;
      setState(() => localError = msg);
      await reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<HarvestViewModel>(),
        l = AppLocalizations.of(context),
        page = vm.lossPage;
    return Scaffold(
      appBar: farmBar(context, l.lossRecords),
      bottomNavigationBar: page?.editable == true
          ? FarmPrimaryAction(
              selected == null ? l.recordLoss : l.correctLoss,
              icon: Icons.check,
              onPressed: vm.busy ? null : write,
            )
          : null,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (vm.busy) const LinearProgressIndicator(),
            if (vm.error != null)
              FarmNotice(
                requestError(l, vm.error!),
                icon: Icons.info_outline,
                action: l.retry,
                onAction: reload,
              ),
            if (page != null) ...[
              Text(
                '${l.harvestBatch} ${widget.batch}',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              HarvestSummary(page.balance),
              const SizedBox(height: 16),
              if (page.editable)
                FarmPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 12,
                    children: [
                      Text(
                        selected == null ? l.recordLoss : l.correctLoss,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      TextField(
                        controller: quantity,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: l.lossQuantity,
                          errorText:
                              localError ?? fieldError(l, vm.error, 'quantity'),
                        ),
                        onChanged: (_) {
                          if (localError != null) {
                            setState(() => localError = null);
                          }
                        },
                      ),
                      DropdownButtonFormField<String>(
                        key: ValueKey((selected?.id, unit)),
                        initialValue: unit,
                        decoration: InputDecoration(labelText: l.cropUnit),
                        items: [
                          DropdownMenuItem(value: 'kg', child: Text(l.unitKg)),
                          DropdownMenuItem(
                            value: 'maund',
                            child: Text(l.unitMaund),
                          ),
                        ],
                        onChanged: (v) {
                          if (v != null) setState(() => unit = v);
                        },
                      ),
                      TextField(
                        controller: date,
                        readOnly: true,
                        decoration: InputDecoration(
                          labelText: l.lossDate,
                          errorText: fieldError(l, vm.error, 'loss_date'),
                        ),
                        onTap: () async {
                          final initial =
                              DateTime.tryParse(date.text) ?? DateTime.now();
                          final value = await showDatePicker(
                            context: context,
                            initialDate: initial,
                            firstDate: DateTime(
                              initial.year < 1900 ? initial.year : 1900,
                            ),
                            lastDate: DateTime(
                              initial.year > 2200 ? initial.year : 2200,
                              12,
                              31,
                            ),
                          );
                          if (value != null && mounted) {
                            date.text = value
                                .toIso8601String()
                                .split('T')
                                .first;
                          }
                        },
                      ),
                      TextField(
                        controller: details,
                        decoration: InputDecoration(
                          labelText: l.harvestNotes,
                          errorText: fieldError(l, vm.error, 'details'),
                        ),
                      ),
                      if (selected != null)
                        TextButton(
                          onPressed: () => select(null),
                          child: Text(l.farmCancel),
                        ),
                    ],
                  ),
                ),
              const SizedBox(height: 16),
              Text(
                l.lossHistory,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              if (page.items.isEmpty) Text(l.noLosses),
              for (final row in page.items)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: FarmPanel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${row.input.quantity} ${row.input.unit == "kg" ? l.unitKg : l.unitMaund} · ${row.input.date}',
                        ),
                        if (row.input.details.isNotEmpty)
                          Text(row.input.details),
                        if (row.reversed)
                          Text(l.lossReversed)
                        else if (page.editable)
                          Wrap(
                            children: [
                              TextButton(
                                onPressed: vm.busy ? null : () => select(row),
                                child: Text(l.correctLoss),
                              ),
                              TextButton(
                                onPressed: vm.busy
                                    ? null
                                    : () => write(reversal: row),
                                child: Text(l.reverseLoss),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
              if (page.last > 1)
                Wrap(
                  children: [
                    TextButton(
                      onPressed: !vm.busy && page.page > 1
                          ? () => vm.loadLosses(
                              widget.batch,
                              number: page.page - 1,
                            )
                          : null,
                      child: Text(l.prevPageLabel),
                    ),
                    TextButton(
                      onPressed: !vm.busy && page.page < page.last
                          ? () => vm.loadLosses(
                              widget.batch,
                              number: page.page + 1,
                            )
                          : null,
                      child: Text(l.nextPageLabel),
                    ),
                  ],
                ),
            ],
          ],
        ),
      ),
    );
  }
}
