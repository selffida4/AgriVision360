import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/ui/farm_design.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/presentation/form_elements.dart';
import '../models/expense.dart';
import 'expense_labels.dart';
import 'expense_view_model.dart';

class ExpenseEditor extends StatefulWidget {
  const ExpenseEditor({super.key, this.id});
  final int? id;
  @override
  State<ExpenseEditor> createState() => _ExpenseEditorState();
}

class _ExpenseEditorState extends State<ExpenseEditor> {
  final form = GlobalKey<FormState>();
  final amount = TextEditingController(),
      date = TextEditingController(),
      description = TextEditingController();
  String? category, phase, status;
  int? activity, harvest;
  bool initialized = false;
  bool phaseChosen = false;
  bool shared = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) load();
    });
  }

  Future<void> load() async {
    final vm = context.read<ExpenseViewModel>();
    if (!await vm.load(id: widget.id) || !mounted) return;
    if (!initialized && vm.original != null) {
      final v = vm.original!.input;
      amount.text = v.amount;
      date.text = v.date;
      description.text = v.description;
      category = v.category;
      phase = v.phase;
      phaseChosen = true;
      status = v.status;
      activity = v.activity;
      harvest = v.harvest;
    }
    setState(() => initialized = true);
  }

  @override
  void dispose() {
    amount.dispose();
    date.dispose();
    description.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (!form.currentState!.validate()) return;
    final vm = context.read<ExpenseViewModel>(),
        l = AppLocalizations.of(context);
    final ok = await vm.save((
      amount: amount.text.trim(),
      date: date.text,
      category: category!,
      phase: phase!,
      description: description.text,
      status: status!,
      activity: activity,
      harvest: harvest,
    ), shared: shared);
    if (!mounted) return;
    if (ok) {
      showStatus(context, l.farmSaved);
      context.pop(true);
    } else if (vm.error?.status == 409) {
      showStatus(
        context,
        vm.error?.code == 'share_cap' ? l.expAllocationLimit : l.staleCycle,
      );
      await load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context),
        vm = context.watch<ExpenseViewModel>(),
        opts = vm.options;
    InputDecoration dec(String label, String key) => InputDecoration(
      labelText: label,
      errorText: fieldError(l, vm.error, key),
    );
    Widget choice(
      String label,
      String key,
      String? value,
      Map<String, String> options,
      ValueChanged<String?>? select,
    ) => DropdownButtonFormField<String>(
      key: ValueKey((key, value)),
      initialValue: value,
      isExpanded: true,
      decoration: dec(label, key),
      items: options.entries
          .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
          .toList(),
      onChanged: select,
      validator: (v) => v == null ? l.requiredField : null,
    );
    Widget link(
      String label,
      String key,
      int? value,
      List<ExpenseLink> rows,
      ValueChanged<int?> select,
    ) => DropdownButtonFormField<int>(
      initialValue: value ?? 0,
      isExpanded: true,
      decoration: dec(label, key),
      items: [
        DropdownMenuItem(value: 0, child: Text(l.expNone)),
        for (final r in rows)
          DropdownMenuItem(value: r.id, child: Text('#${r.id} · ${r.label}')),
      ],
      onChanged: (v) => select(v == 0 ? null : v),
    );
    return Scaffold(
      appBar: farmBar(context, widget.id == null ? l.expCreate : l.expEdit),
      bottomNavigationBar: initialized && opts?.editable == true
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
              if (initialized && opts != null)
                FarmPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 14,
                    children: [
                      Text(
                        opts.crop ?? l.notRecorded,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      TextFormField(
                        controller: amount,
                        decoration: dec(l.expAmount, 'amount_pkr'),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        validator: (v) =>
                            RegExp(r'^\d{1,18}(?:\.\d{1,2})?$')
                                .hasMatch(v?.trim() ?? '')
                            ? null
                            : l.invalidField,
                      ),
                      TextFormField(
                        controller: date,
                        readOnly: true,
                        decoration: dec(l.expDate, 'expense_date'),
                        validator: (v) =>
                            v == null || v.isEmpty ? l.requiredField : null,
                        onTap: () async {
                          final initial =
                              DateTime.tryParse(date.text) ?? DateTime.now();
                          final v = await showDatePicker(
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
                          if (v != null && mounted) {
                            date.text = v.toIso8601String().split('T').first;
                          }
                        },
                      ),
                      choice(
                        l.expCategory,
                        'category',
                        category,
                        {
                          for (final k in opts.defaults.keys)
                            k: expenseLabel(l, k),
                        },
                        (v) => setState(() {
                          category = v;
                          if (v == 'other') {
                            phase = null;
                            phaseChosen = false;
                          } else if (!phaseChosen) {
                            phase = opts.defaults[v];
                          }
                        }),
                      ),
                      choice(
                        l.expPhase,
                        'phase',
                        phase,
                        {
                          for (final k in [
                            'cultivation',
                            'harvest_post_harvest',
                            'selling',
                          ])
                            k: expenseLabel(l, k),
                        },
                        (v) => setState(() {
                          phase = v;
                          phaseChosen = true;
                        }),
                      ),
                      Text(l.expGuidance),
                      choice(
                        l.expStatus,
                        'status',
                        status,
                        {
                          'estimated': l.expEstimatedOne,
                          'actual': l.expActualOne,
                        },
                        widget.id == null
                            ? (v) => setState(() => status = v)
                            : null,
                      ),
                      if (status == 'estimated') Text(l.expExplain),
                      if (widget.id == null)
                        Material(
                          type: MaterialType.transparency,
                          child: CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(l.sharedExpense),
                            subtitle: Text(l.sharedHint),
                            value: shared,
                            onChanged: (v) =>
                                setState(() => shared = v ?? false),
                          ),
                        ),
                      TextField(
                        controller: description,
                        decoration: dec(l.expDescription, 'description'),
                        minLines: 2,
                        maxLines: 5,
                      ),
                      link(
                        l.expActivity,
                        'activity_id',
                        activity,
                        opts.activities,
                        (v) => setState(() => activity = v),
                      ),
                      link(
                        l.expHarvest,
                        'harvest_id',
                        harvest,
                        opts.harvests,
                        (v) => setState(() => harvest = v),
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
