import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/session_controller.dart';
import '../../../core/ui/farm_design.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/models/account.dart';
import '../../auth/presentation/form_elements.dart';
import 'market_labels.dart';
import 'market_view_model.dart';

const costKeys = [
  'transport',
  'packaging',
  'commission',
  'loading_unloading',
  'other',
];
String offerLabel(AppLocalizations l, String key) => switch (key) {
  'offer_completed' || 'completed' => l.saleCompleted,
  'proposed' => l.mkProposed,
  'accepted' || 'offer_accepted' => l.mkAccepted,
  'withdrawn' || 'offer_withdrawn' => l.mkWithdrawn,
  'declined' || 'offer_declined' => l.mkDeclined,
  'ended' => l.mkEnded,
  'cancelled' || 'offer_cancelled' => l.mkCancelled,
  'accept' => l.mkAccept,
  'cancel' => l.mkCancel,
  'decline' => l.mkDecline,
  'withdraw' => l.mkWithdraw,
  'manual' => l.mkManual,
  'in_app' => l.mkInApp,
  'transport' => l.costTransport,
  'packaging' => l.costPackaging,
  'commission' => l.costCommission,
  'loading_unloading' => l.costLoadingUnloading,
  'other' => l.mkOtherCost,
  'offer_received' => l.mkReceived,
  'offer_expired' || 'validity_expired' => l.mkExpiredOffer,
  'listing_expired' => l.mkExpiredListing,
  'listing_closed' => l.mkListingClosed,
  'listing_removed' || 'moderation_remove' => l.mkListingRemoved,
  'moderation_dismiss' => l.modDismissed,
  'moderation_hide' => l.modHidden,
  'moderation_restore_listing' => l.modRestored,
  'moderation_suspend' => l.modSuspended,
  'moderation_reinstate' => l.modReinstated,
  'enquiry_received' => l.mkEnquiryReceived,
  'enquiry_response' => l.mkEnquiryResponse,
  _ => marketLabel(l, key),
};
Future<bool> confirmOffer(
  BuildContext context,
  String label,
  String message,
) async {
  final l = AppLocalizations.of(context);
  return await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(label),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text(l.farmCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(l.mkConfirm),
            ),
          ],
        ),
      ) ??
      false;
}

class OfferHub extends StatefulWidget {
  const OfferHub({
    this.id,
    this.notifications = false,
    this.listing = '',
    super.key,
  });
  final int? id;
  final bool notifications;
  final String listing;
  @override
  State<OfferHub> createState() => _HubState();
}

class _HubState extends State<OfferHub> {
  String status = '';
  late String listing = widget.listing;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) load();
    });
  }

  void load([int page = 1]) {
    final vm = context.read<MarketViewModel>();
    if (widget.notifications) {
      vm.loadNotices(page);
    } else if (widget.id != null) {
      vm.loadOffer(widget.id!);
    } else {
      vm.loadOffers(page, status, listing);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context),
        vm = context.watch<MarketViewModel>(),
        row = vm.offer;
    String date(DateTime d) =>
        '${MaterialLocalizations.of(context).formatMediumDate(d)} · ${MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(d))}';
    return Scaffold(
      appBar: farmBar(
        context,
        widget.notifications
            ? l.mkNotice
            : widget.id != null
            ? l.mkOffers
            : context.read<SessionController>().account?.role ==
                  AccountRole.farmer
            ? l.mkIncomingOffers
            : l.mkSubmittedOffers,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (vm.busy) const LinearProgressIndicator(),
          if (vm.error != null)
            FarmNotice(
              requestError(l, vm.error!),
              icon: Icons.info_outline,
              action: l.retry,
              onAction: load,
            ),
          if (widget.notifications) ...[
            if (!vm.busy && vm.error == null && vm.notices.isEmpty)
              Text(l.mkNoNotice),
            for (final n in vm.notices)
              Card(
                child: ListTile(
                  leading: Icon(
                    n.read
                        ? Icons.mail_outline
                        : Icons.mark_email_unread_outlined,
                  ),
                  title: Text(offerLabel(l, n.event)),
                  subtitle: Text(
                    [
                      if (n.reportReason != null)
                        marketLabel(l, n.reportReason!),
                      n.read ? l.mkRead : l.mkUnread,
                      date(n.at),
                    ].join(' · '),
                  ),
                  onTap: vm.busy
                      ? null
                      : () async {
                          if (!await vm.readNotice(n.id) || !context.mounted) {
                            return;
                          }
                          final dest = switch (n.type) {
                            'enquiry' => '/enquiries/${n.target}',
                            'offer' => '/offers/${n.target}',
                            'listing' => '/marketplace/listing/${n.target}',
                            _ => null,
                          };
                          if (dest != null) await context.push(dest);
                          if (mounted) load(vm.marketPage);
                        },
                ),
              ),
          ] else if (widget.id == null) ...[
            if (vm.offerCount != null)
              FarmPanel(
                highlight: true,
                child: Text(
                  '${l.mkOffers} · ${vm.offerCount}',
                  style: Theme.of(context).textTheme.headlineSmall
                      ?.copyWith(color: Colors.white),
                ),
              ),
            const SizedBox(height: 12),
            TextFormField(
              initialValue: listing,
              decoration: InputDecoration(labelText: l.mkListingId),
              keyboardType: TextInputType.number,
              onFieldSubmitted: (v) {
                listing = v.trim();
                load();
              },
            ),
            DropdownButtonFormField<String>(
              initialValue: status,
              decoration: InputDecoration(labelText: l.mkStatus),
              items: [
                for (final s in [
                  '',
                  'proposed',
                  'accepted',
                  'declined',
                  'withdrawn',
                  'cancelled',
                  'expired',
                  'ended',
                ])
                  DropdownMenuItem(
                    value: s,
                    child: Text(s.isEmpty ? l.marketAll : offerLabel(l, s)),
                  ),
              ],
              onChanged: vm.busy
                  ? null
                  : (v) {
                      setState(() => status = v ?? '');
                      load();
                    },
            ),
            if (!vm.busy && vm.error == null && vm.offers.isEmpty)
              Text(l.mkNoOffers),
            for (final o in vm.offers)
              Card(
                child: ListTile(
                  title: Text(o.title),
                  subtitle: Text(
                    '${offerLabel(l, o.source)} · ${offerLabel(l, o.status)}\n${o.quantity} ${marketLabel(l, o.unit)} · ${l.rupeePrefix} ${o.price} ${marketLabel(l, o.basis)}\n${date(o.expires)}',
                  ),
                  onTap: () async {
                    await context.push('/offers/${o.id}');
                    if (mounted) load(vm.marketPage);
                  },
                ),
              ),
          ] else if (row != null)
            FarmPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: [
                  Text(
                    row.title,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  Text(
                    '${offerLabel(l, row.source)} · ${offerLabel(l, row.status)}',
                  ),
                  Text(
                    '${l.mkQty} · ${row.quantity} ${marketLabel(l, row.unit)}',
                  ),
                  Text(
                    '${l.mkPrice} · ${row.price} ${marketLabel(l, row.basis)}',
                  ),
                  Text('${l.mkOfferExpiry} · ${date(row.expires)}'),
                  if (row.remaining != null)
                    Text(
                      '${l.remainingQuantity} · ${row.remaining} ${l.unitKg}',
                    ),
                  if (row.status == 'accepted')
                    Text('${l.mkReserve} · ${row.kg} ${l.unitKg}'),
                  if (row.remaining == '0.000') Text(l.mkUnavailable),
                  if (row.reason != null) Text(offerLabel(l, row.reason!)),
                  if (row.buyer != null) Text(row.buyer!),
                  if (row.contact != null) Text(row.contact!),
                  Text(l.mkCosts),
                  for (final k in costKeys)
                    Text(
                      '${offerLabel(l, k)} · ${k == "commission" && row.costs["commission_pct"] != null ? "${row.costs["commission_pct"]}%" : row.costs[k] ?? l.notRecorded}',
                    ),
                  Text(l.mkHistory),
                  for (final h in row.history)
                    Text('${offerLabel(l, h.status)} · ${h.at}'),
                  for (final a in row.actions)
                    FilledButton(
                      onPressed: vm.busy
                          ? null
                          : () async {
                              if (!await confirmOffer(
                                    context,
                                    offerLabel(l, a),
                                    row.title,
                                  ) ||
                                  !context.mounted) {
                                return;
                              }
                              final ok = await vm.action(row.id, a);
                              if (context.mounted) {
                                showStatus(
                                  context,
                                  ok ? l.farmSaved : l.marketInvalid,
                                );
                              }
                            },
                      child: Text(offerLabel(l, a)),
                    ),
                  if (row.saleCycle != null)
                    FilledButton.icon(
                      onPressed: () async {
                        await context.push(
                          '/sale-cycles/${row.saleCycle}/new?offer=${row.id}',
                        );
                        if (mounted) load();
                      },
                      icon: const Icon(Icons.receipt_long),
                      label: Text(l.recordSale),
                    ),
                  if (row.source == 'in_app')
                    TextButton(
                      onPressed: () => context.push('/reports/offer/${row.id}'),
                      child: Text(l.marketReport),
                    ),
                ],
              ),
            ),
          if (widget.id == null)
            Wrap(
              children: [
                if (vm.marketPage > 1)
                  TextButton(
                    onPressed: vm.busy ? null : () => load(vm.marketPage - 1),
                    child: Text(l.marketPrevious),
                  ),
                if (vm.marketPage < vm.marketLast)
                  TextButton(
                    onPressed: vm.busy ? null : () => load(vm.marketPage + 1),
                    child: Text(l.marketNext),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class OfferEditor extends StatefulWidget {
  const OfferEditor(this.listing, {super.key});
  final int listing;
  @override
  State<OfferEditor> createState() => _EditorState();
}

class _EditorState extends State<OfferEditor> {
  String unit = 'kg', basis = 'per_kg';
  final fields = <String, String>{'valid_minutes': '1440'};
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<MarketViewModel>().loadDetail(widget.listing);
    });
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<MarketViewModel>(),
        l = AppLocalizations.of(context),
        row = vm.detail,
        account = context.read<SessionController>().account!;
    final manual = account.role == AccountRole.farmer;
    final label = manual ? l.mkVerbal : l.mkSubmit;
    Widget field(String key, String name, {bool number = false}) =>
        TextFormField(
          initialValue: fields[key],
          decoration: InputDecoration(
            labelText: name,
            errorText: vm.error?.fields.containsKey(key) == true
                ? l.marketInvalid
                : null,
          ),
          keyboardType: number
              ? const TextInputType.numberWithOptions(decimal: true)
              : null,
          onChanged: (v) => fields[key] = v.trim(),
        );
    Widget units(
      String current,
      List<String> choices,
      ValueChanged<String> update,
    ) => DropdownButtonFormField<String>(
      initialValue: current,
      items: [
        for (final c in choices)
          DropdownMenuItem(value: c, child: Text(marketLabel(l, c))),
      ],
      onChanged: (s) {
        if (s != null) setState(() => update(s));
      },
    );
    return Scaffold(
      appBar: farmBar(context, label),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              if (vm.busy) const LinearProgressIndicator(),
              if (vm.error != null)
                FarmNotice(
                  requestError(l, vm.error!),
                  icon: Icons.info_outline,
                  action: row == null ? l.retry : null,
                  onAction: row == null
                      ? () => vm.loadDetail(widget.listing)
                      : null,
                ),
              if (row != null) ...[
                FarmPanel(
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.grass_outlined),
                    title: Text(
                      row.title,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    subtitle: Text(
                      '${l.remainingQuantity} · ${row.remaining ?? l.notRecorded} ${l.unitKg}',
                    ),
                  ),
                ),
                field('quantity', l.mkQty, number: true),
                units(unit, ['kg', 'maund'], (s) => unit = s),
                field('price_pkr', l.mkPrice, number: true),
                units(basis, ['per_kg', 'per_maund'], (s) => basis = s),
                if (manual) ...[
                  Text(l.mkManual),
                  field('buyer_name', l.mkBuyer),
                  field('buyer_contact', l.mkContact),
                ] else
                  field('valid_minutes', l.mkValidity, number: true),
                Text(l.mkCosts),
                for (final k in costKeys)
                  field('estimated_costs.$k', offerLabel(l, k), number: true),
                field(
                  'estimated_costs.commission_pct',
                  l.commissionPct,
                  number: true,
                ),
                Text(l.mkWarning),
                FilledButton(
                  onPressed:
                      vm.busy ||
                          !(manual
                              ? row.owner == account.id &&
                                    row.category == 'crop' &&
                                    [
                                      'active',
                                      'partially_available',
                                    ].contains(row.status)
                              : row.canPropose)
                      ? null
                      : () async {
                          if (!await confirmOffer(
                                context,
                                label,
                                l.mkWarning,
                              ) ||
                              !context.mounted) {
                            return;
                          }
                          final ok = await vm.sendOffer(row.id, (
                            quantity: fields['quantity'] ?? '',
                            unit: unit,
                            price: fields['price_pkr'] ?? '',
                            basis: basis,
                            minutes: manual
                                ? null
                                : int.tryParse(fields['valid_minutes'] ?? '') ??
                                      0,
                            costs: {
                              if ((fields['estimated_costs.commission_pct'] ??
                                      '')
                                  .isNotEmpty)
                                'commission_pct':
                                    fields['estimated_costs.commission_pct'],
                              for (final k in costKeys)
                                k: (fields['estimated_costs.$k'] ?? '').isEmpty
                                    ? null
                                    : fields['estimated_costs.$k'],
                            },
                            buyer: manual ? fields['buyer_name'] : null,
                            contact: manual ? fields['buyer_contact'] : null,
                          ));
                          if (ok && context.mounted) {
                            showStatus(context, l.farmSaved);
                            context.pop(true);
                          }
                        },
                  child: Text(label),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
