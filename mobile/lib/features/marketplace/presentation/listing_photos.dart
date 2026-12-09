import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../l10n/app_localizations.dart';
import '../data/market_repository.dart';
import 'market_view_model.dart';

class ListingPhoto extends StatefulWidget {
  const ListingPhoto(this.listing, this.image, {super.key});
  final int listing, image;
  @override
  State<ListingPhoto> createState() => _ListingPhotoState();
}

class _ListingPhotoState extends State<ListingPhoto> {
  late Future<Uint8List> bytes;
  void load() {
    bytes = context.read<MarketViewModel>().image(widget.listing, widget.image);
  }

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void didUpdateWidget(ListingPhoto old) {
    super.didUpdateWidget(old);
    if (old.listing != widget.listing || old.image != widget.image) load();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List>(
    future: bytes,
    builder: (context, s) {
      if (s.hasError) {
        return IconButton(
          onPressed: () => setState(load),
          icon: const Icon(Icons.refresh),
          tooltip: AppLocalizations.of(context).retry,
        );
      }
      if (s.connectionState != ConnectionState.done) {
        return const Center(child: CircularProgressIndicator());
      }
      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.memory(s.requireData, fit: BoxFit.cover, cacheWidth: 720),
      );
    },
  );
}

class ListingPhotoEditor extends StatelessWidget {
  const ListingPhotoEditor(this.listing, {super.key});
  final MarketListing listing;
  @override
  Widget build(BuildContext context) {
    final vm = context.watch<MarketViewModel>(),
        l = AppLocalizations.of(context);
    final ids = vm.editedImages ?? listing.images;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          children: [
            for (final id in ids)
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 90,
                    height: 90,
                    child: ListingPhoto(listing.id, id),
                  ),
                  IconButton(
                    onPressed: vm.busy
                        ? null
                        : () => vm.removePhoto(listing, id),
                    tooltip: l.marketRemovePhoto,
                    icon: const Icon(Icons.delete_outline),
                  ),
                ],
              ),
          ],
        ),
        if (ids.length < 5)
          OutlinedButton.icon(
            onPressed: vm.busy ? null : vm.pickPhoto,
            icon: const Icon(Icons.add_photo_alternate_outlined),
            label: Text(l.marketSelectPhoto),
          ),
        if (vm.pendingPhoto != null) ...[
          Image.memory(
            vm.pendingPhoto!,
            height: 100,
            fit: BoxFit.contain,
            cacheWidth: 320,
          ),
          if (vm.error?.fields.containsKey('image') == true)
            Text(l.marketImageRules),
          TextButton(
            onPressed: vm.busy ? null : () => vm.uploadPhoto(listing),
            child: Text(l.marketUploadPhoto),
          ),
        ],
        if (vm.photoFailure != null) Text(l.marketImageRules),
      ],
    );
  }
}
