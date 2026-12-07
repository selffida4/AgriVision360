import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/network/api_client.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/presentation/form_elements.dart';
import 'farms_view_model.dart';

class FarmScreen extends StatefulWidget {
  const FarmScreen({super.key, this.farmId, this.fieldId});
  final int? farmId, fieldId;
  @override
  State<FarmScreen> createState() => _FarmScreenState();
}

class _FarmScreenState extends State<FarmScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _refresh();
    });
  }

  Future<bool> _refresh() {
    final vm = context.read<FarmsViewModel>();
    final farmId = widget.farmId;
    return farmId == null ? vm.list(vm.page) : vm.load(farmId, widget.fieldId);
  }

  Future<void> _open(String path) async {
    await context.push(path);
    if (mounted) await _refresh();
  }

  Future<void> _manage(bool archive) async {
    final vm = context.read<FarmsViewModel>();
    final l = AppLocalizations.of(context);
    final field = vm.field;
    final farm = vm.farm;
    final name = field?.name ?? farm!.name;
    final count = farm?.fieldCount;
    final action = archive ? l.farmArchive : l.farmDelete;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(action),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(name),
            if (count != null) Text('${l.farmCount} · $count'),
            Text(
              archive
                  ? l.archiveWarning
                  : field == null
                  ? l.farmDeleteWarning
                  : l.fieldDeleteWarning,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: Text(l.farmCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: Text(action),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final ok = await vm.manage(
      widget.farmId!,
      widget.fieldId,
      archive: archive,
      fieldCount: count,
    );
    if (!mounted) return;
    if (ok) {
      showStatus(context, archive ? l.farmArchivedSuccess : l.farmDeleted);
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/farm');
      }
    } else if (vm.error?.code == 'field_count_changed') {
      showStatus(context, l.fieldCountChanged);
      await _refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<FarmsViewModel>();
    final l = AppLocalizations.of(context);
    final id = widget.farmId;
    final field = vm.field;
    final farm = vm.farm;
    final title =
        field?.name ??
        farm?.name ??
        (widget.fieldId != null ? l.fieldName : l.myFarm);
    final writable = !(field?.archived ?? farm?.archived ?? true);
    final children = <Widget>[];
    children.add(FarmFeedback(busy: vm.busy, error: vm.error, retry: _refresh));
    if (vm.error?.code == 'linked_history' && writable) {
      children.add(
        OutlinedButton(
          onPressed: () => _manage(true),
          child: Text(l.farmArchive),
        ),
      );
    }
    if (id == null) {
      children.add(
        FilledButton.icon(
          onPressed: vm.busy ? null : () => _open('/farm/new'),
          icon: const Icon(Icons.add),
          label: Text(l.farmCreate),
        ),
      );
      if (vm.records.isEmpty && !vm.busy && vm.error == null) {
        children.add(Text(l.emptyFarms));
      }
      for (final item in vm.records) {
        children.add(
          _RecordTile(item.name, [
            item.location,
            '${l.farmCount} · ${item.fieldCount}',
            if (item.archived) l.farmArchived,
          ], () => _open('/farm/${item.id}')),
        );
      }
      if (vm.lastPage > 1) {
        children.add(
          Wrap(
            children: [
              TextButton(
                onPressed: vm.page > 1 && !vm.busy
                    ? () => vm.list(vm.page - 1)
                    : null,
                child: Text(l.prevPageLabel),
              ),
              TextButton(
                onPressed: vm.page < vm.lastPage && !vm.busy
                    ? () => vm.list(vm.page + 1)
                    : null,
                child: Text(l.nextPageLabel),
              ),
            ],
          ),
        );
      }
    } else if (farm != null || field != null) {
      final path = field == null ? '/farm/$id' : '/farm/$id/fields/${field.id}';
      children.add(Text(field?.location ?? farm!.location));
      if (!writable) children.add(Text(l.farmReadOnly));
      if (writable) {
        children.add(
          OutlinedButton(
            onPressed: vm.busy ? null : () => _open('$path/edit'),
            child: Text(field == null ? l.farmEdit : l.fieldEdit),
          ),
        );
      }
      if (farm != null) {
        children.add(
          Text(
            '${l.fieldList} · ${farm.fieldCount}',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        );
        if (writable) {
          children.add(
            FilledButton.icon(
              onPressed: vm.busy ? null : () => _open('$path/fields/new'),
              icon: const Icon(Icons.add),
              label: Text(l.fieldCreate),
            ),
          );
        }
        if (farm.fields.isEmpty) children.add(Text(l.emptyFields));
        for (final item in farm.fields) {
          children.add(
            _RecordTile(item.name, [
              item.location,
              '${l.landArea} · ${item.area} ${item.unit == 'acre' ? l.acreUnit : l.kanalUnit}',
              if (item.archived) l.farmArchived,
            ], () => _open('$path/fields/${item.id}')),
          );
        }
      }
      if (field != null) {
        children.add(
          Text(
            '${l.landArea} · ${field.area} ${field.unit == 'acre' ? l.acreUnit : l.kanalUnit}',
          ),
        );
        if (field.soil?.isNotEmpty == true) {
          children.add(Text('${l.soilNotes} · ${field.soil}'));
        }
        if (field.water?.isNotEmpty == true) {
          children.add(Text('${l.waterNotes} · ${field.water}'));
        }
        children.add(
          Text(
            '${l.cycleHistory} · ${field.cycleCount}',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        );
        if (field.cycleHistory.isEmpty) children.add(Text(l.emptyHistory));
        children.add(
          OutlinedButton(
            onPressed: () =>
                _open('$path/cycles${writable ? '' : '?readonly=1'}'),
            child: Text(l.cycleHistory),
          ),
        );
        for (final cycle in field.cycleHistory) {
          children.add(
            Text(
              '#${cycle.id} · ${switch (cycle.status) {
                'planned' => l.cropPlanned,
                'growing' => l.cropGrowing,
                'harvested' => l.cropHarvested,
                'completed' => l.cropCompleted,
                'archived' => l.farmArchived,
                _ => cycle.status,
              }}',
            ),
          );
        }
      }
      if (writable) {
        children.add(
          Wrap(
            children: [
              TextButton(
                onPressed: vm.busy ? null : () => _manage(true),
                child: Text(l.farmArchive),
              ),
              TextButton(
                onPressed: vm.busy ? null : () => _manage(false),
                child: Text(l.farmDelete),
              ),
            ],
          ),
        );
      }
    }
    final body = SafeArea(
      child: RefreshIndicator(
        onRefresh: () async {
          await _refresh();
        },
        child: ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          itemCount: children.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (_, index) => children[index],
        ),
      ),
    );
    return id == null
        ? body
        : Scaffold(
            appBar: AppBar(title: Text(title)),
            body: body,
          );
  }
}

class _RecordTile extends StatelessWidget {
  const _RecordTile(this.title, this.lines, this.open);
  final String title;
  final List<String> lines;
  final VoidCallback open;
  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      title: Text(title),
      subtitle: Text(lines.join('\n')),
      trailing: const Icon(Icons.chevron_right),
      onTap: open,
    ),
  );
}

class FarmFeedback extends StatelessWidget {
  const FarmFeedback({super.key, required this.busy, this.error, this.retry});
  final bool busy;
  final ApiFailure? error;
  final VoidCallback? retry;

  @override
  Widget build(BuildContext context) {
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 200);
    return AnimatedSize(
      alignment: AlignmentDirectional.topStart,
      duration: duration,
      child: busy
          ? LinearProgressIndicator(
              semanticsLabel: AppLocalizations.of(context).connecting,
            )
          : error != null
          ? FarmFailure(error: error!, retry: retry)
          : const SizedBox.shrink(),
    );
  }
}

class FarmFailure extends StatelessWidget {
  const FarmFailure({super.key, required this.error, this.retry});
  final ApiFailure error;
  final VoidCallback? retry;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = switch (error.code) {
      'linked_history' => l.hasFarmHistory,
      'archived_read_only' => l.farmReadOnly,
      'active_cycles' => l.hasActiveCycles,
      'field_count_changed' => l.fieldCountChanged,
      _ => requestError(l, error),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(liveRegion: true, child: Text(text)),
        if (retry != null) TextButton(onPressed: retry, child: Text(l.retry)),
      ],
    );
  }
}
