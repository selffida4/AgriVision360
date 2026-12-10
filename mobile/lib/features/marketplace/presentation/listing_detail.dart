import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/session_controller.dart';
import '../../../core/ui/farm_design.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/presentation/form_elements.dart';
import 'listing_photos.dart';
import 'market_labels.dart';
import 'market_view_model.dart';

class ListingDetail extends StatefulWidget {
  const ListingDetail(this.id, {super.key});
  final int id;
  @override
  State<ListingDetail> createState() => _DetailState();
}

class _DetailState extends State<ListingDetail> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<MarketViewModel>().loadDetail(widget.id);
    });
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<MarketViewModel>(),
        l = AppLocalizations.of(context),
        row = vm.detail;
    final own = row?.owner == context.read<SessionController>().account?.id;
    return Scaffold(
      appBar: farmBar(context, l.marketDetails),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (vm.busy) const LinearProgressIndicator(),
          if (vm.error != null)
            FarmNotice(
              requestError(l, vm.error!),
              icon: Icons.info_outline,
              action: l.retry,
              onAction: () => vm.loadDetail(widget.id),
            ),
          if (row != null) ...[
            SizedBox(
              height: 195,
              child: row.images.isEmpty
                  ? const Center(
                      child: Icon(Icons.agriculture_outlined, size: 56),
                    )
                  : PageView(
                      children: [
                        for (final id in row.images) ListingPhoto(row.id, id),
                      ],
                    ),
            ),
            Text(row.title, style: Theme.of(context).textTheme.headlineMedium),
            Text(marketLabel(l, row.status)),
            if (row.amount != null)
              Text(
                '${l.rupeePrefix} ${row.amount} · ${marketLabel(l, row.unit ?? '')}',
                style: Theme.of(context).textTheme.titleLarge,
              )
            else if (row.category == 'crop')
              Text(l.marketContactForPrice),
            if (row.stale) Text(l.marketStale),
            if (row.status == 'unavailable') Text(l.mkUnavailable),
            if (row.category == 'crop') ...[
              if (own)
                OutlinedButton.icon(
                  onPressed: () =>
                      context.push('/marketplace/listing/${row.id}/compare'),
                  icon: const Icon(Icons.compare_arrows),
                  label: Text(l.compareOffers),
                ),
              if (own)
                OutlinedButton(
                  onPressed: () => context.push('/offers?listing=${row.id}'),
                  child: Text(l.mkOffers),
                ),
              FilledButton(
                onPressed:
                    (own
                        ? ['active', 'partially_available'].contains(row.status)
                        : row.canPropose)
                    ? () async {
                        await context.push(
                          '/marketplace/listing/${row.id}/offer',
                        );
                        if (context.mounted) await vm.loadDetail(row.id);
                      }
                    : null,
                child: Text(own ? l.mkVerbal : l.mkSubmit),
              ),
            ],
            if (row.priceUpdated != null)
              Text(
                '${l.marketPriceUpdated} · ${MaterialLocalizations.of(context).formatMediumDate(row.priceUpdated!)}',
              ),
            if (row.expires != null)
              Text(
                '${l.marketExpires} · ${MaterialLocalizations.of(context).formatMediumDate(row.expires!)}',
              ),
            if (row.remaining != null)
              FarmPanel(
                highlight: true,
                child: Text(
                  '${l.remainingQuantity}\n${row.remaining} ${l.unitKg}\n${l.marketAdvertised} · ${row.advertised} ${marketLabel(l, row.quantityUnit ?? '')}',
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(color: Colors.white),
                ),
              ),
            FarmPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(row.location),
                  if (row.availability.isNotEmpty) Text(row.availability),
                  if (row.description.isNotEmpty) Text(row.description),
                ],
              ),
            ),
            if (!own) ...[
              if (row.contact != null)
                Wrap(
                  children: [
                    for (final whatsapp in [false, true])
                      TextButton.icon(
                        onPressed: () async {
                          if (!await vm.openContact(whatsapp) &&
                              context.mounted) {
                            showStatus(context, l.marketContactUnavailable);
                          }
                        },
                        icon: Icon(whatsapp ? Icons.open_in_new : Icons.phone),
                        label: Text(whatsapp ? l.marketWhatsApp : l.marketCall),
                      ),
                  ],
                ),
              if (row.contact != null)
                SelectableText('${l.phone} · ${row.contact}'),
              FilledButton(
                onPressed: !row.canEnquire
                    ? null
                    : () async {
                        await context.push(
                          '/marketplace/listing/${row.id}/enquire',
                        );
                        if (context.mounted) await vm.loadDetail(row.id);
                      },
                child: Text(l.marketSendEnquiry),
              ),
              OutlinedButton.icon(
                onPressed: vm.busy ? null : () => vm.favouriteDetail(row),
                icon: Icon(
                  row.favourite ? Icons.favorite : Icons.favorite_border,
                ),
                label: Text(l.marketFavourites),
              ),
              TextButton(
                onPressed: () => context.push('/reports/listing/${row.id}'),
                child: Text(l.marketReport),
              ),
              TextButton(
                onPressed: () => context.push('/reports/user/${row.owner}'),
                child: Text(l.marketReportOwner),
              ),
            ],
          ],
        ],
      ),
    );
  }
}
