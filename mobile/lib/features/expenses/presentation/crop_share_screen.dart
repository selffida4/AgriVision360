import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/ui/farm_design.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/presentation/form_elements.dart';
import '../models/expense.dart';
import 'expense_screen.dart' show money;
import 'expense_view_model.dart';

class CropShareScreen extends StatefulWidget {
  const CropShareScreen({super.key, required this.id});
  final int id;
  @override
  State<CropShareScreen> createState() => _CropShareScreenState();
}

class _ShareDraft {
  _ShareDraft(this.cycle, String amount)
    : amount = TextEditingController(text: amount);
  int? cycle;
  final TextEditingController amount;
}

class _CropShareScreenState extends State<CropShareScreen> {
  final rows = <_ShareDraft>[];
  final form = GlobalKey<FormState>();
  bool initialized = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) reload();
    });
  }

  Future<void> reload() async {
    final vm = context.read<ExpenseViewModel>();
    if (!await vm.loadAllocation(widget.id) || !mounted) return;
    if (!initialized) {
      setState(() {
        rows.addAll(
          vm.allocation!.shares.map((s) => _ShareDraft(s.cycle, s.amount)),
        );
        initialized = true;
      });
    }
  }

  @override
  void dispose() {
    for (final row in rows) {
      row.amount.dispose();
    }
    super.dispose();
  }

  Future<void> save() async {
    if (!form.currentState!.validate()) return;
    final vm = context.read<ExpenseViewModel>(),
        l = AppLocalizations.of(context);
    final draft = <CropShare>[
      for (final row in rows)
        (cycle: row.cycle!, amount: row.amount.text.trim()),
    ];
    final ok = await vm.saveAllocation(widget.id, draft);
    if (!mounted) return;
    if (ok) {
      showStatus(context, l.sharesSaved);
      context.pop(true);
    } else if (vm.error?.status == 409) {
      showStatus(context, l.staleCycle);
      await reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context),
        vm = context.watch<ExpenseViewModel>(),
        a = vm.allocation,
        opts = vm.options;
    final editable =
        opts?.editable == true &&
        a != null &&
        a.status != 'not_incurred' &&
        a.shares.every(
          (s) => opts!.cycles.any((c) => c.id == s.cycle && c.editable),
        );
    return Scaffold(
      appBar: farmBar(context, l.expAllocate),
      bottomNavigationBar: editable
          ? FarmPrimaryAction(
              l.farmSave,
              icon: Icons.check,
              onPressed: vm.busy ? null : save,
            )
          : null,
      body: SafeArea(
        child: Form(
          key: form,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (vm.busy) const LinearProgressIndicator(),
                if (vm.error != null)
                  FarmNotice(
                    vm.error?.status == 422
                        ? l.shareReview
                        : requestError(l, vm.error!),
                    icon: Icons.info_outline,
                    action: l.retry,
                    onAction: reload,
                  ),
                if (a != null && opts != null) ...[
                  FarmPanel(
                    highlight: true,
                    child: DefaultTextStyle(
                      style: Theme.of(context).textTheme.bodyMedium!
                          .copyWith(color: Colors.white, fontSize: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 8,
                        children: [
                          Text(l.originalExpense),
                          Text(
                            money(l, a.amount),
                            style: Theme.of(context).textTheme.headlineMedium
                                ?.copyWith(color: Colors.white),
                          ),
                          Text(
                            a.status == 'estimated'
                                ? l.expEstimatedOne
                                : a.status == 'not_incurred'
                                ? l.resolveEstimate
                                : l.expActualOne,
                          ),
                          Text(
                            '${l.savedAllocation} · ${money(l, a.allocated)}',
                          ),
                          Text('${l.unallocated} · ${money(l, a.unallocated)}'),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(l.shareGuidance),
                  if (a.status == 'estimated') Text(l.expExplain),
                  if (rows.isEmpty)
                    FarmNotice(l.emptyShares, icon: Icons.splitscreen_outlined),
                  for (final (i, row) in rows.indexed)
                    Padding(
                      key: ObjectKey(row),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: FarmPanel(
                        child: Column(
                          spacing: 12,
                          children: [
                            DropdownButtonFormField<int>(
                              initialValue: row.cycle,
                              isExpanded: true,
                              decoration: InputDecoration(
                                labelText: l.expCrop,
                                errorText: fieldError(
                                  l,
                                  vm.error,
                                  'shares.$i.cycle_id',
                                ),
                              ),
                              items: [
                                for (final c in opts.cycles.where(
                                  (c) => c.editable || row.cycle == c.id,
                                ))
                                  DropdownMenuItem(
                                    value: c.id,
                                    child: Text(
                                      c.label,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                              ],
                              onChanged: editable && !vm.busy
                                  ? (v) => setState(() => row.cycle = v)
                                  : null,
                              validator: (v) =>
                                  v == null ? l.requiredField : null,
                            ),
                            TextFormField(
                              controller: row.amount,
                              enabled: editable && !vm.busy,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: InputDecoration(
                                labelText: l.cropShareAmount,
                                errorText:
                                    vm.error?.fields.containsKey(
                                          'shares.$i.amount_pkr',
                                        ) ==
                                        true
                                    ? l.shareLimit
                                    : null,
                              ),
                              validator: (v) =>
                                  RegExp(r'^\d{1,18}(?:\.\d{1,2})?$')
                                      .hasMatch(v?.trim() ?? '')
                                  ? null
                                  : l.invalidField,
                            ),
                            if (editable)
                              TextButton.icon(
                                onPressed: vm.busy
                                    ? null
                                    : () {
                                        setState(() => rows.remove(row));
                                        WidgetsBinding.instance
                                            .addPostFrameCallback((_) {
                                              row.amount.dispose();
                                            });
                                      },
                                icon: const Icon(Icons.remove_circle_outline),
                                label: Text(l.removeShare),
                              ),
                          ],
                        ),
                      ),
                    ),
                  if (editable && opts.cycles.any((c) => c.editable))
                    OutlinedButton.icon(
                      onPressed: vm.busy
                          ? null
                          : () =>
                                setState(() => rows.add(_ShareDraft(null, ''))),
                      icon: const Icon(Icons.add),
                      label: Text(l.addShare),
                    ),
                  if (!opts.cycles.any((c) => c.editable))
                    Text(l.noEligibleCrops),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
