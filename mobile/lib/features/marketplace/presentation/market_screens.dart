import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/session_controller.dart';
import '../../../core/ui/farm_design.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/presentation/form_elements.dart';
import '../data/market_repository.dart';
import 'market_labels.dart';
import 'listing_photos.dart';
import 'listing_category_field.dart';
import 'market_view_model.dart';

class MarketIndexScreen extends StatefulWidget {
  const MarketIndexScreen({required this.mine, super.key});
  final bool mine;
  @override
  State<MarketIndexScreen> createState() => _MarketIndexState();
}

class _MarketIndexState extends State<MarketIndexScreen> {
  Future<void> selectFilters() async {
    final vm = context.read<MarketViewModel>(),
        l = AppLocalizations.of(context);
    final values = Map<String, String>.from(vm.filters);
    final provider =
        context.read<SessionController>().account?.role.value ==
        'service_provider';
    final showCrops = widget.mine ? !provider : provider;
    if (!await vm.loadOptions() || !mounted) return;
    final categories = vm.options!.categories
        .where((c) => c.family == 'crop' ? showCrops : provider || !widget.mine)
        .toList();
    final language = Localizations.localeOf(context).languageCode;
    final selected = values['listing_category_id'];
    values.remove('category');
    final chosen = await showDialog<Map<String, String>>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l.marketFilters),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: categories.any((c) => c.id.toString() == selected)
                    ? selected
                    : '',
                isExpanded: true,
                decoration: InputDecoration(labelText: l.marketCategory),
                items: [
                  DropdownMenuItem(value: '', child: Text(l.marketAll)),
                  for (final category in categories)
                    DropdownMenuItem(
                      value: category.id.toString(),
                      child: Text(category.label(language)),
                    ),
                ],
                onChanged: (v) => values['listing_category_id'] = v ?? '',
              ),
              for (final field in [
                // Free-text availability describes machinery and service schedules.
                ('location', l.farmLocation),
                ('availability', l.marketAvailability),
                if (showCrops) ('crop', l.cropName),
              ])
                TextFormField(
                  initialValue: values[field.$1],
                  decoration: InputDecoration(labelText: field.$2),
                  onChanged: (v) => values[field.$1] = v.trim(),
                ),
              StatefulBuilder(
                builder: (c, update) => CheckboxListTile(
                  value: values['available_only'] == '1',
                  title: Text(l.availableOnly),
                  onChanged: (v) => update(
                    () => values['available_only'] = v == true ? '1' : '',
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: Text(l.farmCancel),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(c, values..removeWhere((k, v) => v.isEmpty)),
            child: Text(l.marketApply),
          ),
        ],
      ),
    );
    if (mounted && chosen != null) {
      await vm.loadPage(widget.mine, 1, selectedFilters: chosen);
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<MarketViewModel>().loadPage(widget.mine, 1);
    });
  }

  Future<void> edit([MarketListing? row]) async {
    await context.push<bool>('/listings/editor', extra: row);
    if (mounted) {
      await context.read<MarketViewModel>().loadPage(widget.mine, 1);
    }
  }

  Future<void> transition(MarketListing row, String action) async {
    final l = AppLocalizations.of(context);
    final label = marketLabel(l, action);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(label),
        content: Text(row.title),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text(l.farmCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(label),
          ),
        ],
      ),
    );
    if (mounted && ok == true) {
      await context.read<MarketViewModel>().transition(row.id, action);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<MarketViewModel>(),
        l = AppLocalizations.of(context),
        account = context.read<SessionController>().account!;
    final page = vm.page;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextField(
          decoration: InputDecoration(
            labelText: l.marketSearch,
            prefixIcon: const Icon(Icons.search),
            suffixIcon: IconButton(
              onPressed: vm.busy ? null : selectFilters,
              tooltip: l.marketFilters,
              icon: const Icon(Icons.tune),
            ),
          ),
          textInputAction: TextInputAction.search,
          enabled: !vm.busy,
          onSubmitted: (v) => vm.loadPage(widget.mine, 1, query: v.trim()),
        ),
        if (!widget.mine)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: FilterChip(
              label: Text(l.marketFavourites),
              selected: vm.savedOnly,
              onSelected: vm.busy
                  ? null
                  : (v) => vm.loadPage(false, 1, saved: v),
            ),
          ),
        if (widget.mine)
          Wrap(
            children: [
              TextButton.icon(
                onPressed: () => context.push('/offers'),
                icon: const Icon(Icons.local_offer_outlined),
                label: Text(l.mkOffers),
              ),
              TextButton.icon(
                onPressed: () => context.push('/notifications'),
                icon: const Icon(Icons.notifications_outlined),
                label: Text(l.mkNotice),
              ),
            ],
          ),
        if (widget.mine)
          OutlinedButton.icon(
            onPressed: () => context.push('/enquiries'),
            icon: const Icon(Icons.mail_outline),
            label: Text(l.marketEnquiries),
          ),
        if (widget.mine)
          FilledButton.icon(
            onPressed: () => edit(),
            icon: const Icon(Icons.add),
            label: Text(l.marketCreate),
          ),
        if (vm.busy) const LinearProgressIndicator(),
        if (vm.error != null)
          FarmNotice(
            requestError(l, vm.error!),
            icon: Icons.info_outline,
            action: l.retry,
            onAction: () => vm.loadPage(widget.mine, page?.page ?? 1),
          ),
        if (page != null && page.rows.isEmpty) Text(l.marketEmpty),
        for (final row in page?.rows ?? <MarketListing>[])
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: FarmPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (row.images.isNotEmpty)
                    SizedBox(
                      height: 140,
                      width: double.infinity,
                      child: ListingPhoto(row.id, row.images.first),
                    )
                  else
                    const SizedBox(
                      height: 80,
                      child: Center(child: Icon(Icons.agriculture_outlined)),
                    ),
                  TextButton(
                    onPressed: () =>
                        context.push('/marketplace/listing/${row.id}'),
                    child: Text(
                      row.title,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  Text(row.location),
                  Text(marketLabel(l, row.status)),
                  if (!widget.mine && row.owner != account.id)
                    IconButton(
                      tooltip: l.marketFavourites,
                      onPressed: vm.busy ? null : () => vm.toggleFavourite(row),
                      icon: Icon(
                        row.favourite ? Icons.favorite : Icons.favorite_border,
                      ),
                    ),
                  if (row.amount != null)
                    Text(
                      '${l.rupeePrefix} ${row.amount} ${marketLabel(l, row.unit ?? '')}',
                    ),
                  if (row.availability.isNotEmpty) Text(row.availability),
                  if (row.category == 'crop' && row.amount == null)
                    Text(l.marketContactForPrice),
                  if (row.stale) Text(l.marketStale),
                  if (row.remaining != null)
                    Text(
                      '${l.remainingQuantity} · ${row.remaining} ${l.unitKg}',
                    ),
                  if (row.advertised != null)
                    Text(
                      '${l.marketAdvertised} · ${row.advertised} ${marketLabel(l, row.quantityUnit ?? '')}',
                    ),
                  if (widget.mine &&
                      [
                        'draft',
                        'active',
                        'paused',
                        'partially_available',
                        'unavailable',
                      ].contains(row.status))
                    Wrap(
                      children: [
                        for (final a in [
                          if ([
                            'active',
                            'partially_available',
                            'unavailable',
                          ].contains(row.status))
                            'pause',
                          if (row.status == 'paused') 'resume',
                          'close',
                        ])
                          TextButton(
                            onPressed: vm.busy
                                ? null
                                : () => transition(row, a),
                            child: Text(marketLabel(l, a)),
                          ),
                      ],
                    ),
                  if (row.owner == account.id &&
                      !['closed', 'removed', 'expired'].contains(row.status))
                    TextButton.icon(
                      onPressed: () => edit(row),
                      icon: const Icon(Icons.edit_outlined),
                      label: Text(l.marketEdit),
                    ),
                  if (row.owner != account.id)
                    Wrap(
                      children: [
                        TextButton(
                          onPressed: () =>
                              context.push('/reports/listing/${row.id}'),
                          child: Text(l.marketReport),
                        ),
                        TextButton(
                          onPressed: () =>
                              context.push('/reports/user/${row.owner}'),
                          child: Text(l.marketReportOwner),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        if (page != null)
          Wrap(
            children: [
              if (page.page > 1)
                TextButton(
                  onPressed: vm.busy
                      ? null
                      : () => vm.loadPage(widget.mine, page.page - 1),
                  child: Text(l.marketPrevious),
                ),
              if (page.page < page.last)
                TextButton(
                  onPressed: vm.busy
                      ? null
                      : () => vm.loadPage(widget.mine, page.page + 1),
                  child: Text(l.marketNext),
                ),
            ],
          ),
      ],
    );
  }
}

class MarketFormScreen extends StatefulWidget {
  const MarketFormScreen.editor({this.listing, super.key})
    : type = null,
      id = null;
  const MarketFormScreen.report({
    required this.type,
    required this.id,
    super.key,
  }) : listing = null;
  final MarketListing? listing;
  final String? type;
  final int? id;
  @override
  State<MarketFormScreen> createState() => _MarketFormState();
}

class _MarketFormState extends State<MarketFormScreen> {
  final form = GlobalKey<FormState>();
  late final title = TextEditingController(text: widget.listing?.title);
  late final location = TextEditingController(text: widget.listing?.location);
  late final availability = TextEditingController(
    text: widget.listing?.availability,
  );
  late final amount = TextEditingController(text: widget.listing?.amount);
  late final description = TextEditingController(
    text: widget.listing?.description,
  );
  String? reason;
  late int? categoryId = widget.listing?.categoryId;
  bool get reporting => widget.type != null;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) load();
    });
  }

  Future<void> load() async {
    final vm = context.read<MarketViewModel>();
    if (await vm.loadOptions(type: widget.type, id: widget.id) &&
        mounted &&
        widget.listing != null) {
      vm.chooseCategory(widget.listing!.category);
      vm.chooseUnit(widget.listing!.unit);
    }
  }

  @override
  void dispose() {
    for (final c in [title, location, availability, amount, description]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> submit(bool publish) async {
    if (!form.currentState!.validate()) return;
    final vm = context.read<MarketViewModel>();
    final ok = reporting
        ? await vm.report(
            widget.type!,
            widget.id!,
            reason!,
            description.text.trim(),
          )
        : await vm.save(
            (
              title: title.text.trim(),
              category: vm.category!,
              unit: vm.unit!,
              amount: amount.text.trim(),
              location: location.text.trim(),
              availability: availability.text.trim(),
              description: description.text.trim(),
            ),
            widget.listing?.id,
            publish,
            categoryId: categoryId,
          );
    if (!mounted || !ok) return;
    final l = AppLocalizations.of(context);
    showStatus(context, reporting ? l.marketReceipt : l.farmSaved);
    context.pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<MarketViewModel>(),
        l = AppLocalizations.of(context),
        opts = vm.options;
    String? serverError(String key) =>
        vm.error?.fields.containsKey(key) == true ? l.marketInvalid : null;
    Widget select(
      String key,
      String label,
      String? value,
      Iterable<String> codes,
      ValueChanged<String?> change,
    ) => DropdownButtonFormField<String>(
      key: ValueKey(
        key == 'billing_unit' ? 'billing_unit-${vm.category}' : key,
      ),
      initialValue: codes.contains(value) ? value : null,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        errorText: serverError(key),
      ),
      items: [
        for (final code in codes)
          DropdownMenuItem(value: code, child: Text(marketLabel(l, code))),
      ],
      validator: (v) => v == null ? l.requiredField : null,
      onChanged: vm.busy ? null : change,
    );
    Widget input(
      String key,
      String label,
      TextEditingController ctrl, {
      bool optional = false,
      bool numeric = false,
    }) => TextFormField(
      controller: ctrl,
      enabled: !vm.busy,
      keyboardType: numeric
          ? const TextInputType.numberWithOptions(decimal: true)
          : null,
      decoration: InputDecoration(
        labelText: label,
        errorText: serverError(key),
      ),
      validator: (v) =>
          !optional && (v ?? '').trim().isEmpty ? l.requiredField : null,
    );
    return Scaffold(
      appBar: farmBar(
        context,
        reporting
            ? l.marketReport
            : widget.listing == null
            ? l.marketCreate
            : l.marketEdit,
      ),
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
                  action: opts == null ? l.retry : null,
                  onAction: opts == null ? load : null,
                ),
              if (opts != null)
                FarmPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 16,
                    children: [
                      if (reporting) ...[
                        if (vm.targetLabel != null)
                          Text(
                            vm.targetLabel!,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                        select(
                          'reason',
                          l.marketReason,
                          reason,
                          opts.reasons,
                          (v) => setState(() => reason = v),
                        ),
                        input(
                          'explanation',
                          l.marketExplain,
                          description,
                          optional: true,
                        ),
                        FilledButton(
                          onPressed: vm.busy ? null : () => submit(false),
                          child: Text(l.marketSubmit),
                        ),
                      ] else ...[
                        select(
                          'category',
                          l.marketCategory,
                          vm.category,
                          opts.units.keys.where(
                            (type) =>
                                opts.categories.any((c) => c.supports(type)),
                          ),
                          (value) {
                            categoryId = null;
                            vm.chooseCategory(value);
                          },
                        ),
                        if (vm.category != null)
                          ListingCategoryField(
                            options: opts,
                            type: vm.category!,
                            selected: categoryId,
                            error: serverError('listing_category_id'),
                            onChanged: (id) => setState(() => categoryId = id),
                          ),
                        input('title', l.marketTitle, title),
                        if (widget.listing != null)
                          ListingPhotoEditor(widget.listing!),
                        select(
                          'billing_unit',
                          l.marketBilling,
                          vm.unit,
                          opts.units[vm.category] ?? [],
                          vm.chooseUnit,
                        ),
                        input('price_pkr', l.expAmount, amount, numeric: true),
                        input('location', l.farmLocation, location),
                        input(
                          'availability',
                          l.marketAvailability,
                          availability,
                        ),
                        input(
                          'description',
                          l.expDescription,
                          description,
                          optional: true,
                        ),
                        if (widget.listing == null ||
                            widget.listing!.status == 'draft')
                          FilledButton(
                            onPressed: vm.busy ? null : () => submit(true),
                            child: Text(l.marketPublish),
                          ),
                        OutlinedButton(
                          onPressed: vm.busy ? null : () => submit(false),
                          child: Text(
                            widget.listing == null ? l.marketDraft : l.save,
                          ),
                        ),
                      ],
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
