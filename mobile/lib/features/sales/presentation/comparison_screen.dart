import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../l10n/app_localizations.dart';
import '../../../core/ui/farm_design.dart';
import '../../auth/presentation/form_elements.dart';
import '../../marketplace/presentation/offer_screens.dart' show offerLabel;
import '../../marketplace/presentation/market_labels.dart';
import '../../expenses/presentation/expense_screen.dart' show money;
import '../data/comparison_repository.dart';
import 'comparison_view_model.dart';

class ComparisonScreen extends StatefulWidget {
  const ComparisonScreen({super.key});
  @override
  State<ComparisonScreen> createState() => _ComparisonState();
}

class _ComparisonState extends State<ComparisonScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<ComparisonViewModel>().load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ComparisonViewModel>(),
        l = AppLocalizations.of(context),
        r = vm.result;
    return Scaffold(
      appBar: farmBar(context, l.compareOffers),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (vm.loading) const LinearProgressIndicator(),
          if (vm.error != null)
            FarmNotice(
              requestError(l, vm.error!),
              icon: Icons.info_outline,
              action: l.retry,
              onAction: () => vm.load(ids: vm.selection),
            ),
          if (r != null) ...[
            Text(r.title, style: Theme.of(context).textTheme.titleLarge),
            if (r.eligible.isEmpty) Text(l.mkNoOffers),
            if (r.eligible.length > 1)
              Wrap(
                spacing: 6,
                children: [
                  for (final id in r.eligible)
                    FilterChip(
                      label: Text('#$id'),
                      selected: vm.selection?.contains(id) ?? true,
                      onSelected: (checked) {
                        final next = {...(vm.selection ?? r.eligible)};
                        if (checked) {
                          next.add(id);
                        } else {
                          next.remove(id);
                        }
                        if (next.isNotEmpty) vm.load(ids: next);
                      },
                    ),
                ],
              ),
            if (r.complete.isNotEmpty) ...[
              FarmPanel(
                highlight: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.highestEstimate,
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(color: Colors.white),
                    ),
                    Text(
                      money(l, r.complete.first.net),
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(color: Colors.white),
                    ),
                    Text(
                      r.complete
                          .where((o) => o.rank == 1)
                          .map((o) => '#${o.id}')
                          .join(' / '),
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(color: Colors.white),
                    ),
                  ],
                ),
              ),
              Text(
                l.completeEstimates,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              for (final o in r.complete) _OfferCard(o),
            ],
            if (r.incomplete.isNotEmpty) ...[
              Text(
                l.incompleteEstimates,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              for (final o in r.incomplete) _OfferCard(o),
            ],
            FarmNotice(l.compareNotice, icon: Icons.info_outline),
          ],
        ],
      ),
    );
  }
}

class _OfferCard extends StatelessWidget {
  const _OfferCard(this.offer);
  final ComparedOffer offer;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context), o = offer;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: FarmPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 6,
          children: [
            Text(
              '#${o.id} · ${offerLabel(l, o.source)}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text(
              '${o.quantity} ${marketLabel(l, o.unit)} · ${money(l, o.price)} ${marketLabel(l, o.basis)}',
            ),
            Text(
              o.rank == null
                  ? l.maximumEstimate
                  : '${l.offerRank} ${o.rank}${o.tied ? ' · ${l.offerTie}' : ''}',
            ),
            Text(
              money(l, o.net ?? o.maximum),
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            if (o.perMaund != null)
              Text('${l.netPerMaund} · ${money(l, o.perMaund)}'),
            Text('${l.proposedGross} · ${money(l, o.gross)}'),
            Text('${l.knownCosts} · ${money(l, o.known)}'),
            if (o.rank == null)
              Text(
                o.costs.entries
                    .where((e) => e.value == null)
                    .map((e) => offerLabel(l, e.key))
                    .join(' · '),
              ),
            Material(
              type: MaterialType.transparency,
              child: ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: Text(l.costBreakdown),
                children: [
                  for (final e in o.costs.entries)
                    Text(
                      '${offerLabel(l, e.key)} · ${e.value == null ? l.notRecorded : money(l, e.value)}${e.key == 'commission' && o.percent != null ? ' (${o.percent}%)' : ''}',
                    ),
                ],
              ),
            ),
            if (o.couldLead) Text(l.missingCouldLead),
            TextButton(
              onPressed: () => context.push('/offers/${o.id}'),
              child: Text(l.viewTerms),
            ),
          ],
        ),
      ),
    );
  }
}
