import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../l10n/app_localizations.dart';
import '../../auth/presentation/form_elements.dart';
import '../../farms/presentation/farm_screens.dart';
import '../models/crop_cycle.dart';
import 'cycle_screen.dart';
import 'cycles_view_model.dart';

class CycleEditor extends StatefulWidget {
  const CycleEditor({super.key, this.id});
  final int? id;
  @override
  State<CycleEditor> createState() => _CycleEditorState();
}

class _CycleEditorState extends State<CycleEditor> {
  final form = GlobalKey<FormState>();
  final values = {
    for (final k in [
      'crop',
      'variety',
      'season',
      'sowing_date',
      'expected_harvest_date',
      'expected_quantity',
      'budget_pkr',
    ])
      k: TextEditingController(),
  };
  String? unit;
  bool ready = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) load();
    });
  }

  Future<void> load() async {
    final vm = context.read<CyclesViewModel>();
    if (!await vm.load(id: widget.id, options: true) || !mounted) return;
    final r = vm.record;
    if (r != null) {
      final saved = {
        'crop': r.crop,
        'variety': r.variety,
        'season': r.season,
        'sowing_date': r.sowingDate,
        'expected_harvest_date': r.expectedDate,
        'expected_quantity': r.quantity,
        'budget_pkr': r.budget,
      };
      saved.forEach((k, v) => values[k]!.text = v ?? '');
      unit = r.unit;
    }
    setState(() => ready = true);
  }

  @override
  void dispose() {
    for (final c in values.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> date(String key) async {
    final now = DateTime.now();
    final selected = await showDatePicker(
      context: context,
      initialDate: DateTime.tryParse(values[key]!.text) ?? now,
      firstDate: DateTime(1),
      lastDate: DateTime(9999, 12, 31),
    );
    if (selected != null && mounted) {
      values[key]!.text = selected.toIso8601String().split('T').first;
    }
  }

  Future<void> save() async {
    if (!form.currentState!.validate()) return;
    String v(String k) => values[k]!.text.trim();
    final ok = await context.read<CyclesViewModel>().save(
      widget.id,
      CropPlan(
        crop: v('crop'),
        variety: v('variety'),
        season: v('season'),
        sowingDate: v('sowing_date'),
        expectedDate: v('expected_harvest_date'),
        quantity: v('expected_quantity'),
        unit: unit,
        budget: v('budget_pkr'),
      ),
    );
    if (mounted && ok) {
      showStatus(context, AppLocalizations.of(context).cycleUpdated);
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/farm');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CyclesViewModel>();
    final l = AppLocalizations.of(context);
    Widget input(
      String k,
      String label, {
      bool required = false,
      bool numeric = false,
      bool calendar = false,
    }) => TextFormField(
      controller: values[k],
      enabled: !vm.busy,
      readOnly: calendar,
      onTap: calendar ? () => date(k) : null,
      decoration: InputDecoration(
        labelText: required ? '$label *' : label,
        errorText: vm.error?.fields.containsKey(k) == true
            ? l.checkFarmValue
            : null,
        suffixIcon: calendar && !required
            ? IconButton(
                icon: const Icon(Icons.clear),
                tooltip: l.farmCancel,
                onPressed: () => values[k]!.clear(),
              )
            : null,
      ),
      keyboardType: numeric
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.text,
      textDirection: numeric || calendar ? TextDirection.ltr : null,
      validator: (s) =>
          required && (s ?? '').trim().isEmpty ? l.requiredField : null,
    );
    return Scaffold(
      appBar: AppBar(title: Text(widget.id == null ? l.newCycle : l.editCycle)),
      body: Form(
        key: form,
        child: FormColumn(
          children: [
            FarmFeedback(
              busy: vm.busy,
              error: vm.error?.fields.isEmpty == true ? vm.error : null,
              retry: ready ? null : load,
            ),
            if (ready &&
                (vm.page!.parentArchived ||
                    ['completed', 'archived'].contains(vm.record?.status)))
              Text(l.farmReadOnly)
            else if (ready) ...[
              input('crop', l.cropName, required: true),
              Wrap(
                spacing: 6,
                children: [
                  for (final name in vm.page!.suggestions)
                    ActionChip(
                      label: Text(cropLabel(l, name)),
                      onPressed: vm.busy
                          ? null
                          : () => values['crop']!.text = name,
                    ),
                ],
              ),
              input('season', l.seasonName, required: true),
              input(
                'sowing_date',
                l.sowingDateLabel,
                required: true,
                calendar: true,
              ),
              input('variety', l.varietyName),
              input('expected_harvest_date', l.expectedDate, calendar: true),
              input('expected_quantity', l.expectedQuantity, numeric: true),
              DropdownButtonFormField<String>(
                initialValue: unit,
                decoration: InputDecoration(
                  labelText: l.cropUnit,
                  errorText:
                      vm.error?.fields.containsKey('quantity_unit') == true
                      ? l.checkFarmValue
                      : null,
                ),
                items: [
                  DropdownMenuItem(value: null, child: Text(l.notRecorded)),
                  DropdownMenuItem(value: 'kg', child: Text(l.unitKg)),
                  DropdownMenuItem(value: 'maund', child: Text(l.unitMaund)),
                ],
                onChanged: vm.busy ? null : (v) => setState(() => unit = v),
              ),
              input('budget_pkr', l.planBudget, numeric: true),
              FilledButton(
                onPressed: vm.busy ? null : save,
                child: Text(l.farmSave),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
