import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/ui/farm_design.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/presentation/form_elements.dart';
import '../../cycles/presentation/cycle_screen.dart' show cropLabel;
import 'harvest_view_model.dart';

class HarvestEditor extends StatefulWidget {
  const HarvestEditor({super.key, this.id});
  final int? id;
  @override
  State<HarvestEditor> createState() => _HarvestEditorState();
}

class _HarvestEditorState extends State<HarvestEditor> {
  final quantity = TextEditingController(),
      grade = TextEditingController(),
      notes = TextEditingController(),
      date = TextEditingController();
  final form = GlobalKey<FormState>();
  String unit = 'kg';
  bool initialized = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) load();
    });
  }

  Future<void> load() async {
    final vm = context.read<HarvestViewModel>();
    if (!await vm.load(id: widget.id) || !mounted) return;
    final b = vm.detail?.batch;
    if (!initialized && b != null) {
      date.text = b.date;
      quantity.text = b.quantity;
      unit = b.unit;
      grade.text = b.grade ?? '';
      notes.text = b.notes ?? '';
    }
    setState(() => initialized = true);
  }

  @override
  void dispose() {
    quantity.dispose();
    grade.dispose();
    notes.dispose();
    date.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (!form.currentState!.validate()) return;
    final vm = context.read<HarvestViewModel>(),
        l = AppLocalizations.of(context);
    if (widget.id != null) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(l.correctHarvest),
          content: Text(l.confirmCorrection),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text(l.farmCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(l.farmSave),
            ),
          ],
        ),
      );
      if (ok != true || !mounted) return;
    }
    final ok = await vm.save((
      date: date.text,
      quantity: quantity.text.trim(),
      unit: unit,
      grade: grade.text.trim(),
      notes: notes.text.trim(),
    ), widget.id);
    if (!mounted) return;
    if (ok) {
      showStatus(context, l.farmSaved);
      context.pop(true);
    } else if (vm.error?.status == 409) {
      showStatus(context, l.staleCycle);
      await load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context),
        vm = context.watch<HarvestViewModel>();
    final canSave = vm.overview?.editable ?? vm.detail?.editable ?? false;
    final crop = vm.overview?.crop ?? vm.detail?.crop;
    InputDecoration decoration(String label, String key) => InputDecoration(
      labelText: label,
      errorText: fieldError(l, vm.error, key),
    );
    return Scaffold(
      appBar: farmBar(
        context,
        widget.id == null ? l.recordHarvest : l.correctHarvest,
      ),
      bottomNavigationBar: initialized && canSave
          ? FarmPrimaryAction(
              l.farmSave,
              icon: Icons.check,
              onPressed: vm.busy ? null : save,
            )
          : null,
      body: SafeArea(
        child: Form(
          key: form,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              if (vm.busy) const LinearProgressIndicator(),
              if (vm.error != null)
                FarmNotice(
                  requestError(l, vm.error!),
                  icon: Icons.info_outline,
                  action: initialized ? null : l.retry,
                  onAction: load,
                ),
              if (initialized && !canSave)
                FarmNotice(l.staleCycle, icon: Icons.lock_outline),
              if (initialized && canSave)
                FarmPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 16,
                    children: [
                      if (crop != null)
                        Text(
                          cropLabel(l, crop),
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      TextFormField(
                        controller: date,
                        readOnly: true,
                        decoration: decoration(l.harvestDate, 'harvest_date')
                            .copyWith(
                              suffixIcon: const Icon(
                                Icons.calendar_today_outlined,
                              ),
                            ),
                        validator: (v) =>
                            v == null || v.isEmpty ? l.requiredField : null,
                        onTap: () async {
                          final now = DateTime.now(),
                              initial = DateTime.tryParse(date.text) ?? now;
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
                      TextFormField(
                        controller: quantity,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: decoration(l.harvestQuantity, 'quantity'),
                        validator: (v) =>
                            v == null ||
                                !RegExp(r'^\d+(\.\d+)?$').hasMatch(v.trim()) ||
                                !RegExp('[1-9]').hasMatch(v)
                            ? l.invalidField
                            : null,
                      ),
                      DropdownButtonFormField<String>(
                        initialValue: unit,
                        decoration: decoration(l.cropUnit, 'unit'),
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
                        controller: grade,
                        decoration: decoration(l.harvestGrade, 'grade'),
                      ),
                      TextField(
                        controller: notes,
                        minLines: 2,
                        maxLines: 5,
                        decoration: decoration(l.harvestNotes, 'notes'),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
