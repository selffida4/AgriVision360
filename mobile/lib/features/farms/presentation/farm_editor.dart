import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../l10n/app_localizations.dart';
import '../../auth/presentation/form_elements.dart';
import '../models/farm_record.dart';
import 'farm_screens.dart';
import 'farms_view_model.dart';

class FarmEditor extends StatefulWidget {
  const FarmEditor({
    super.key,
    this.farmId,
    this.fieldId,
    this.isField = false,
  });
  final int? farmId, fieldId;
  final bool isField;
  @override
  State<FarmEditor> createState() => _FarmEditorState();
}

class _FarmEditorState extends State<FarmEditor> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController(),
      _location = TextEditingController(),
      _area = TextEditingController(),
      _soil = TextEditingController(),
      _water = TextEditingController();
  String? _unit;
  late bool _ready;
  bool get _editing =>
      widget.isField ? widget.fieldId != null : widget.farmId != null;
  @override
  void initState() {
    super.initState();
    _ready = !_editing;
    if (_editing) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _load();
      });
    }
  }

  Future<void> _load() async {
    final vm = context.read<FarmsViewModel>();
    if (!await vm.load(widget.farmId!, widget.fieldId) || !mounted) return;
    final f = vm.field;
    _name.text = f?.name ?? vm.farm!.name;
    _location.text = f?.location ?? vm.farm!.location;
    if (f != null) {
      _area.text = f.area;
      _unit = f.unit;
      _soil.text = f.soil ?? '';
      _water.text = f.water ?? '';
    }
    setState(() => _ready = true);
  }

  @override
  void dispose() {
    for (final c in [_name, _location, _area, _soil, _water]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final vm = context.read<FarmsViewModel>();
    final ok = widget.isField
        ? await vm.saveField(
            widget.farmId!,
            widget.fieldId,
            FieldDraft(
              _name.text,
              _location.text,
              _area.text,
              _unit!,
              _soil.text,
              _water.text,
            ),
          )
        : await vm.saveFarm(
            widget.farmId,
            FarmDraft(_name.text, _location.text),
          );
    if (!mounted || !ok) return;
    showStatus(context, AppLocalizations.of(context).farmSaved);
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/farm');
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<FarmsViewModel>();
    final l = AppLocalizations.of(context);
    final writable = !(vm.field?.archived ?? vm.farm?.archived ?? false);
    final errors = vm.error?.fields ?? {};
    Widget input(
      TextEditingController c,
      String key,
      String label, {
      bool optional = false,
      bool numeric = false,
    }) => TextFormField(
      controller: c,
      enabled: !vm.busy && writable,
      decoration: InputDecoration(
        labelText: label,
        errorText: errors.containsKey(key)
            ? (numeric ? l.badArea : l.checkFarmValue)
            : null,
      ),
      keyboardType: numeric
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.text,
      textDirection: numeric ? TextDirection.ltr : null,
      validator: (value) =>
          !optional && (value ?? '').trim().isEmpty ? l.requiredField : null,
    );
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isField
              ? (_editing ? l.fieldEdit : l.fieldCreate)
              : (_editing ? l.farmEdit : l.farmCreate),
        ),
      ),
      body: Form(
        key: _form,
        child: FormColumn(
          children: [
            FarmFeedback(
              busy: vm.busy,
              error: errors.isEmpty ? vm.error : null,
              retry: !_ready ? _load : null,
            ),
            if (_ready) ...[
              if (!writable) Text(l.farmReadOnly),
              input(_name, 'name', widget.isField ? l.fieldName : l.farmName),
              input(_location, 'location', l.farmLocation),
              if (widget.isField) ...[
                input(_area, 'area', l.landArea, numeric: true),
                DropdownButtonFormField<String>(
                  initialValue: _unit,
                  decoration: InputDecoration(
                    labelText: l.landUnit,
                    errorText: errors.containsKey('area_unit')
                        ? l.checkFarmValue
                        : null,
                  ),
                  items: [
                    DropdownMenuItem(value: 'acre', child: Text(l.acreUnit)),
                    DropdownMenuItem(value: 'kanal', child: Text(l.kanalUnit)),
                  ],
                  onChanged: vm.busy || !writable
                      ? null
                      : (v) => setState(() => _unit = v),
                  validator: (v) => v == null ? l.requiredField : null,
                ),
                input(_soil, 'soil_notes', l.soilNotes, optional: true),
                input(_water, 'water_notes', l.waterNotes, optional: true),
              ],
              FilledButton(
                onPressed: vm.busy || !writable ? null : _save,
                child: Text(l.farmSave),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
