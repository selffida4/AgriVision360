import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/session_controller.dart';
import '../../../core/ui/farm_design.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/presentation/form_elements.dart';
import 'market_labels.dart';
import 'market_view_model.dart';

class EnquiryScreen extends StatefulWidget {
  const EnquiryScreen({this.listing, this.enquiry, super.key});
  final int? listing, enquiry;
  @override
  State<EnquiryScreen> createState() => _EnquiryState();
}

class _EnquiryState extends State<EnquiryScreen> {
  final message = TextEditingController(),
      quantity = TextEditingController(),
      price = TextEditingController();
  String unit = 'kg', basis = 'per_kg', direction = 'incoming';
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) load();
    });
  }

  void load() {
    final vm = context.read<MarketViewModel>();
    if (widget.listing != null) {
      vm.loadDetail(widget.listing!);
    } else if (widget.enquiry != null) {
      vm.loadEnquiry(widget.enquiry!);
    } else {
      vm.loadEnquiries(direction, vm.enquiryPage);
    }
  }

  @override
  void dispose() {
    for (final c in [message, quantity, price]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context),
        vm = context.watch<MarketViewModel>(),
        owner = context.read<SessionController>().account!.id;
    final listing = vm.detail, row = vm.enquiry;
    final composing = widget.listing != null;
    final inbox = !composing && widget.enquiry == null;
    Widget input(
      TextEditingController c,
      String label,
      String key, {
      bool numeric = false,
    }) => TextField(
      controller: c,
      decoration: InputDecoration(
        labelText: label,
        errorText: vm.error?.fields.containsKey(key) == true
            ? l.marketInvalid
            : null,
      ),
      keyboardType: numeric
          ? const TextInputType.numberWithOptions(decimal: true)
          : null,
      enabled: !vm.busy,
    );
    return Scaffold(
      appBar: farmBar(context, l.marketEnquiries),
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
                onAction: load,
              ),
            if (composing && listing != null)
              FarmPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 12,
                  children: [
                    Text(
                      listing.title,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    input(message, l.marketMessage, 'message'),
                    if (listing.category == 'crop') ...[
                      input(
                        quantity,
                        l.marketOptionalQty,
                        'quantity',
                        numeric: true,
                      ),
                      DropdownButtonFormField<String>(
                        initialValue: unit,
                        items: [
                          for (final u in ['kg', 'maund'])
                            DropdownMenuItem(
                              value: u,
                              child: Text(marketLabel(l, u)),
                            ),
                        ],
                        onChanged: (v) => setState(() => unit = v!),
                      ),
                      input(
                        price,
                        l.marketProposedPrice,
                        'price_pkr',
                        numeric: true,
                      ),
                      DropdownButtonFormField<String>(
                        initialValue: basis,
                        items: [
                          for (final u in ['per_kg', 'per_maund'])
                            DropdownMenuItem(
                              value: u,
                              child: Text(marketLabel(l, u)),
                            ),
                        ],
                        onChanged: (v) => setState(() => basis = v!),
                      ),
                    ],
                    FilledButton(
                      onPressed: vm.busy || !listing.canEnquire
                          ? null
                          : () async {
                              final ok = await vm.sendEnquiry(
                                listing.id,
                                message.text.trim(),
                                quantity.text.trim(),
                                unit,
                                price.text.trim(),
                                basis,
                              );
                              if (context.mounted && ok) {
                                showStatus(context, l.marketEnquirySent);
                                context.pop(true);
                              }
                            },
                      child: Text(l.marketSendEnquiry),
                    ),
                  ],
                ),
              ),
            if (inbox) ...[
              Wrap(
                spacing: 8,
                children: [
                  for (final side in ['incoming', 'outgoing'])
                    ChoiceChip(
                      label: Text(
                        side == 'incoming'
                            ? l.marketIncoming
                            : l.marketOutgoing,
                      ),
                      selected: side == direction,
                      onSelected: vm.busy
                          ? null
                          : (_) {
                              setState(() => direction = side);
                              vm.loadEnquiries(side, 1);
                            },
                    ),
                ],
              ),
              if (!vm.busy && vm.error == null && vm.enquiries.isEmpty)
                Text(l.marketNoEnquiries),
              for (final item in vm.enquiries)
                Card(
                  child: ListTile(
                    title: Text(item.title),
                    subtitle: Text(marketLabel(l, item.status)),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () async {
                      await context.push('/enquiries/${item.id}');
                      if (mounted) load();
                    },
                  ),
                ),
              Wrap(
                children: [
                  if (vm.enquiryPage > 1)
                    TextButton(
                      onPressed: vm.busy
                          ? null
                          : () =>
                                vm.loadEnquiries(direction, vm.enquiryPage - 1),
                      child: Text(l.marketPrevious),
                    ),
                  if (vm.enquiryPage < vm.enquiryLast)
                    TextButton(
                      onPressed: vm.busy
                          ? null
                          : () =>
                                vm.loadEnquiries(direction, vm.enquiryPage + 1),
                      child: Text(l.marketNext),
                    ),
                ],
              ),
            ],
            if (row != null)
              FarmPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 12,
                  children: [
                    Text(
                      row.title,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    Text(marketLabel(l, row.status)),
                    if (row.at != null)
                      Text(
                        MaterialLocalizations.of(context)
                            .formatMediumDate(row.at!),
                      ),
                    if (row.message != null) Text(row.message!),
                    if (row.quantity != null)
                      Text('${row.quantity} ${marketLabel(l, row.unit!)}'),
                    if (row.price != null)
                      Text(
                        '${l.rupeePrefix} ${row.price} · ${marketLabel(l, row.basis!)}',
                      ),
                    if (row.response != null) Text(row.response!),
                    if (row.closedAt != null)
                      Text(
                        '${row.closedBy == row.owner ? l.closedByOwner : l.closedBySender} · ${MaterialLocalizations.of(context).formatMediumDate(row.closedAt!)}',
                      ),
                    if (row.status == 'responded')
                      OutlinedButton(
                        onPressed: vm.busy
                            ? null
                            : () async {
                                final ok = await showDialog<bool>(
                                  context: context,
                                  builder: (c) => AlertDialog(
                                    title: Text(l.closeEnquiry),
                                    content: Text(l.confirmEnquiryClose),
                                    actions: [
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.pop(c, false),
                                        child: Text(l.farmCancel),
                                      ),
                                      FilledButton(
                                        onPressed: () => Navigator.pop(c, true),
                                        child: Text(l.closeEnquiry),
                                      ),
                                    ],
                                  ),
                                );
                                if (ok == true &&
                                    context.mounted &&
                                    await vm.closeEnquiry(row.id) &&
                                    context.mounted) {
                                  showStatus(context, l.enquiryClosed);
                                }
                              },
                        child: Text(l.closeEnquiry),
                      ),
                    if (row.owner == owner && row.status == 'new') ...[
                      input(message, l.marketReply, 'response'),
                      FilledButton(
                        onPressed: vm.busy
                            ? null
                            : () async {
                                if (await vm.respond(
                                      row.id,
                                      message.text.trim(),
                                    ) &&
                                    context.mounted) {
                                  message.clear();
                                  showStatus(context, l.marketEnquirySent);
                                }
                              },
                        child: Text(l.marketReply),
                      ),
                    ],
                    TextButton(
                      onPressed: () =>
                          context.push('/marketplace/listing/${row.listing}'),
                      child: Text(l.marketDetails),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
