import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../activities/presentation/activity_screens.dart' show activityLabel;

import '../../../core/network/api_client.dart';
import '../../../core/ui/farm_design.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/presentation/form_elements.dart';
import '../data/report_repository.dart';

class AdviceViewModel extends ChangeNotifier {
  AdviceViewModel(this.repo);
  final ReportRepository repo;
  List<CropAdviceItem> items = [];
  bool busy = false, disposed = false;
  ApiFailure? error;
  Future<void> refresh([CropAdviceItem? dismiss]) async {
    if (busy) return;
    busy = true;
    error = null;
    notifyListeners();
    try {
      items = await repo.advice(dismiss);
    } on ApiFailure catch (e) {
      error = e;
    } finally {
      busy = false;
      if (!disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    disposed = true;
    super.dispose();
  }
}

class AdviceScreen extends StatefulWidget {
  const AdviceScreen({super.key});
  @override
  State<AdviceScreen> createState() => _AdviceState();
}

class _AdviceState extends State<AdviceScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<AdviceViewModel>().refresh();
    });
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AdviceViewModel>(),
        l = AppLocalizations.of(context);
    return Scaffold(
      appBar: farmBar(context, l.cropAdvice),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (vm.busy) const LinearProgressIndicator(),
          if (vm.error != null)
            FarmNotice(
              requestError(l, vm.error!),
              icon: Icons.info_outline,
              action: l.retry,
              onAction: vm.refresh,
            ),
          if (!vm.busy && vm.error == null && vm.items.isEmpty)
            Text(l.noAdvice),
          for (final a in vm.items)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: FarmPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 8,
                  children: [
                    Text(
                      '${a.crop} · ${l.adviceRule} ${a.rule}',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    Text(switch (a.rule) {
                      'A' => l.overdueAdvice,
                      'B' => l.overrunAdvice,
                      'C' => l.approachingAdvice,
                      'E' => l.compareAdvice,
                      'F' => l.performanceAdvice,
                      _ => l.missingAdvice,
                    }),
                    if (a.date != null) Text('${l.plannedDate} · ${a.date}'),
                    if (a.expectedDate != null)
                      Text('${l.expectedDate} · ${a.expectedDate}'),
                    for (final task in a.tasks)
                      Text(
                        '#${task.id} · ${activityLabel(l, task.type)} · ${task.date}',
                      ),
                    if (a.rule == 'E') ...[
                      Text(
                        '${l.completeEstimates} · ${a.ranked.map((id) => "#$id").join(", ")}',
                      ),
                      Text(
                        '${l.incompleteEstimates} · ${a.unranked.map((id) => "#$id").join(", ")}',
                      ),
                      Text(l.compareNotice),
                    ],
                    if (a.rule == 'F') ...[
                      Text(a.unit == 'kg' ? l.harvestDifference : l.budget),
                      Text('${l.expectedFigure} · ${a.expected} ${a.unit}'),
                      Text('${l.recordedFigure} · ${a.observed} ${a.unit}'),
                      Text(
                        '${a.direction == "below" ? l.belowPlan : l.abovePlan} · ${a.difference} ${a.unit}${a.percent == null ? "" : " (${a.percent}%)"}',
                      ),
                    ],
                    if (a.sources.isNotEmpty)
                      Text(
                        '${l.reviewRecord} · ${a.sources.map((id) => "#$id").join(", ")}',
                      ),
                    if (a.activity != null)
                      Text('${l.activityType} #${a.activity}'),
                    if (a.planned != null)
                      Text('${l.expPlanned} · ${l.rupeePrefix} ${a.planned}'),
                    if (a.actual != null)
                      Text('${l.expSpent} · ${l.rupeePrefix} ${a.actual}'),
                    if (a.overrun != null)
                      Text('${l.expOverrun} · ${l.rupeePrefix} ${a.overrun}'),
                    if (a.missing != null)
                      Text(switch (a.missing) {
                        'sale_cost_confirmation' => l.costIncomplete,
                        'actual_expense' => l.expEstimatedOne,
                        'recorded_harvest' => l.noHarvestBatches,
                        _ => l.expNoActual,
                      }),
                    if (a.sale != null) Text('${l.saleDetails} #${a.sale}'),
                    if (a.expense != null)
                      Text(
                        '${l.expDetail} #${a.expense} · ${l.rupeePrefix} ${a.estimate}',
                      ),
                    if (a.note != null) Text(a.note!),
                    Text(l.adviceLimit),
                    Wrap(
                      children: [
                        TextButton(
                          onPressed: () async {
                            await context.push(a.path);
                            if (mounted) await vm.refresh();
                          },
                          child: Text(l.reviewRecord),
                        ),
                        TextButton(
                          onPressed: vm.busy
                              ? null
                              : () async {
                                  await vm.refresh(a);
                                  if (context.mounted && vm.error == null) {
                                    showStatus(context, l.adviceDismissed);
                                  }
                                },
                          child: Text(l.dismissAdvice),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
