import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/ui/farm_design.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/presentation/form_elements.dart';
import '../data/market_repository.dart';
import 'listing_photos.dart';
import 'listing_category_field.dart';
import 'market_labels.dart';
import 'market_view_model.dart';

class CropListingEditor extends StatefulWidget {
  const CropListingEditor({this.row, super.key});
  final MarketListing? row;
  @override
  State<CropListingEditor> createState() => _CropListingEditorState();
}

class _CropListingEditorState extends State<CropListingEditor> {
  final form = GlobalKey<FormState>();
  late int? batch = widget.row?.harvest;
  late int? categoryId = widget.row?.categoryId;
  late String quantity = widget.row?.advertised ?? '',
      unit = widget.row?.quantityUnit ?? 'kg',
      price = widget.row?.amount ?? '',
      basis = widget.row?.unit ?? 'per_kg',
      location = widget.row?.location ?? '',
      description = widget.row?.description ?? '';
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<MarketViewModel>().loadBatches();
    });
  }

  Future<void> save(bool publish) async {
    if (!form.currentState!.validate()) return;
    final success = await context.read<MarketViewModel>().saveCrop(
      id: widget.row?.id,
      harvest: batch!,
      categoryId: categoryId,
      location: location.trim(),
      description: description.trim(),
      quantity: quantity.trim(),
      unit: unit,
      price: price.trim(),
      basis: basis,
      publish: publish,
    );
    if (success && mounted) {
      showStatus(context, AppLocalizations.of(context).farmSaved);
      context.pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context),
        vm = context.watch<MarketViewModel>(),
        options = vm.batches;
    String? req(String? v) => (v ?? '').trim().isEmpty ? l.requiredField : null;
    InputDecoration decoration(String key, String label) => InputDecoration(
      labelText: label,
      errorText: vm.error?.fields.containsKey(key) == true
          ? l.marketInvalid
          : null,
    );
    final match = options?.where((o) => o.id == batch).firstOrNull;
    return Scaffold(
      appBar: farmBar(
        context,
        widget.row == null ? l.marketCreate : l.marketEdit,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 16,
              children: [
                if (vm.busy) const LinearProgressIndicator(),
                if (vm.error != null)
                  FarmNotice(
                    requestError(l, vm.error!),
                    icon: Icons.info_outline,
                    action: options == null ? l.retry : null,
                    onAction: options == null ? vm.loadBatches : null,
                  ),
                if (options != null && options.isEmpty)
                  Text(l.noHarvestBatches),
                if (options != null && options.isNotEmpty) ...[
                  DropdownButtonFormField<int>(
                    initialValue: match?.id,
                    isExpanded: true,
                    decoration: decoration('harvest_id', l.harvestBatch),
                    items: [
                      for (final b in options)
                        DropdownMenuItem(
                          value: b.id,
                          child: Text(b.label, overflow: TextOverflow.ellipsis),
                        ),
                    ],
                    onChanged: widget.row == null && !vm.busy
                        ? (id) => setState(() => batch = id)
                        : null,
                    validator: (id) => id == null ? l.requiredField : null,
                  ),
                  if (vm.options != null)
                    ListingCategoryField(
                      options: vm.options!,
                      type: 'crop',
                      selected: categoryId,
                      error:
                          vm.error?.fields.containsKey('listing_category_id') ==
                              true
                          ? l.marketInvalid
                          : null,
                      onChanged: (id) => setState(() => categoryId = id),
                    ),
                  if (match != null)
                    Text('${l.remainingQuantity} · ${match.kg} ${l.unitKg}'),
                  TextFormField(
                    initialValue: quantity,
                    decoration: decoration(
                      'advertised_quantity',
                      l.marketAdvertised,
                    ),
                    validator: req,
                    onChanged: (v) => quantity = v,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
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
                  TextFormField(
                    initialValue: price,
                    decoration: decoration('price_pkr', l.marketOptionalPrice),
                    onChanged: (v) => price = v,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                  ),
                  DropdownButtonFormField<String>(
                    initialValue: basis,
                    decoration: decoration('billing_unit', l.marketBilling),
                    items: [
                      for (final b in ['per_kg', 'per_maund'])
                        DropdownMenuItem(
                          value: b,
                          child: Text(marketLabel(l, b)),
                        ),
                    ],
                    onChanged: (v) => setState(() => basis = v!),
                  ),
                  TextFormField(
                    initialValue: location,
                    decoration: decoration('location', l.farmLocation),
                    validator: req,
                    onChanged: (v) => location = v,
                  ),
                  TextFormField(
                    initialValue: description,
                    decoration: decoration('description', l.expDescription),
                    onChanged: (v) => description = v,
                  ),
                  if (widget.row != null) ListingPhotoEditor(widget.row!),
                  if (widget.row == null || widget.row!.status == 'draft')
                    FilledButton(
                      onPressed: vm.busy ? null : () => save(true),
                      child: Text(l.marketPublish),
                    ),
                  OutlinedButton(
                    onPressed: vm.busy ? null : () => save(false),
                    child: Text(widget.row == null ? l.marketDraft : l.save),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
