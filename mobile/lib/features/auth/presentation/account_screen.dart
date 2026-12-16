import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/session_controller.dart';
import '../../../l10n/app_localizations.dart';
import '../models/account.dart';
import 'form_elements.dart';
import 'form_view_model.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key, this.account});

  final Account? account;

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _phone;
  late final TextEditingController _email;
  late final TextEditingController _area;
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  late AccountRole _role;
  late String _language;
  late String _visibility;
  late final Set<String> _selected;
  bool _categoryRequired = false;

  bool get _registration => widget.account == null;
  bool get _provider => _role == AccountRole.provider;

  @override
  void initState() {
    super.initState();
    final account = widget.account;
    _name = TextEditingController(text: account?.name);
    _phone = TextEditingController(text: account?.phone);
    _email = TextEditingController(text: account?.email);
    _area = TextEditingController(text: account?.area);
    _role = account?.role ?? AccountRole.farmer;
    _language = account?.language ?? context.read<SessionController>().language;
    _visibility = account?.visibility ?? 'hidden';
    _selected = {...?account?.categories};
    if (_provider) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.read<FormViewModel>().loadCategories();
      });
    }
  }

  @override
  void dispose() {
    for (final controller in [
      _name,
      _phone,
      _email,
      _area,
      _password,
      _confirmation,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  String _categoryName(AppLocalizations l10n, String key) => switch (key) {
    'machinery_sales' => l10n.machinerySales,
    'machinery_rental' => l10n.machineryRental,
    'labour' => l10n.labour,
    'agricultural_services' => l10n.agriculturalServices,
    _ => key,
  };

  Future<void> _save(FormViewModel vm) async {
    setState(() => _categoryRequired = _provider && _selected.isEmpty);
    if (!_form.currentState!.validate() || _categoryRequired) return;

    final input = AccountInput(
      name: _name.text,
      phone: _phone.text,
      email: _email.text,
      area: _area.text,
      role: _role,
      language: _language,
      categories: _selected.toList(),
    );
    final saved = _registration
        ? await vm.register(input, _password.text, _confirmation.text)
        : await vm.save(input, _visibility);
    if (!mounted || !saved) return;
    if (_registration) {
      context.read<SessionController>().selectLanguage(_language);
      showStatus(
        context,
        lookupAppLocalizations(Locale(_language)).accountCreated,
      );
      context.go('/login');
    } else {
      showStatus(context, lookupAppLocalizations(Locale(_language)).saved);
    }
  }

  Widget _categoryFields(FormViewModel vm, AppLocalizations l10n) {
    final keys = vm.categories;
    final error =
        fieldError(l10n, vm.failure, 'service_categories') ??
        (_categoryRequired ? l10n.selectCategory : null);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.categories, style: Theme.of(context).textTheme.titleMedium),
        if (vm.loadingCategories) const LinearProgressIndicator(),
        if (vm.categoryError case final failure?) ...[
          RequestFeedback(error: failure),
          TextButton(onPressed: vm.loadCategories, child: Text(l10n.retry)),
        ],
        if (keys?.isEmpty == true) Text(l10n.noCategories),
        if (keys != null)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final key in keys)
                FilterChip(
                  label: Text(_categoryName(l10n, key)),
                  selected: _selected.contains(key),
                  onSelected: vm.busy
                      ? null
                      : (checked) {
                          vm.clearFailure();
                          setState(() {
                            if (checked) {
                              _selected.add(key);
                              _categoryRequired = false;
                            } else {
                              _selected.remove(key);
                            }
                          });
                        },
                ),
            ],
          ),
        if (error != null)
          Text(
            error,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<FormViewModel>();
    final l10n = AppLocalizations.of(context);
    final content = Form(
      key: _form,
      child: FormColumn(
        children: [
          if (_registration)
            DropdownButtonFormField<AccountRole>(
              initialValue: _role,
              decoration: InputDecoration(labelText: l10n.role),
              items: [
                DropdownMenuItem(
                  value: AccountRole.farmer,
                  child: Text(l10n.farmer),
                ),
                DropdownMenuItem(
                  value: AccountRole.provider,
                  child: Text(l10n.serviceProvider),
                ),
              ],
              onChanged: vm.busy
                  ? null
                  : (value) {
                      if (value == null) return;
                      vm.clearFailure();
                      setState(() {
                        _role = value;
                        _categoryRequired = false;
                      });
                      if (_provider && vm.categories == null) {
                        vm.loadCategories();
                      }
                    },
            ),
          FormFieldInput(
            controller: _name,
            label: l10n.fullName,
            field: 'name',
            failure: vm.failure,
            onEdited: vm.clearFailure,
          ),
          FormFieldInput(
            controller: _phone,
            label: l10n.phone,
            field: 'phone',
            failure: vm.failure,
            onEdited: vm.clearFailure,
            keyboardType: TextInputType.phone,
          ),
          FormFieldInput(
            controller: _email,
            label: l10n.optionalEmail,
            field: 'email',
            failure: vm.failure,
            onEdited: vm.clearFailure,
            requiredField: false,
            keyboardType: TextInputType.emailAddress,
          ),
          FormFieldInput(
            controller: _area,
            label: _provider ? l10n.serviceArea : l10n.district,
            field: 'district_or_service_area',
            failure: vm.failure,
            onEdited: vm.clearFailure,
          ),
          if (_provider) _categoryFields(vm, l10n),
          DropdownButtonFormField<String>(
            initialValue: _language,
            decoration: InputDecoration(
              labelText: l10n.language,
              errorText: fieldError(l10n, vm.failure, 'preferred_language'),
            ),
            items: const [
              DropdownMenuItem(value: 'en', child: Text('English')),
              DropdownMenuItem(value: 'ur', child: Text('اردو')),
            ],
            onChanged: vm.busy
                ? null
                : (value) {
                    if (value == null) return;
                    vm.clearFailure();
                    setState(() => _language = value);
                    if (_registration) {
                      context.read<SessionController>().selectLanguage(value);
                    }
                  },
          ),
          if (_registration) ...[
            FormFieldInput(
              controller: _password,
              label: l10n.password,
              field: 'password',
              failure: vm.failure,
              onEdited: vm.clearFailure,
              secret: true,
            ),
            FormFieldInput(
              controller: _confirmation,
              label: l10n.passwordConfirm,
              field: 'password_confirmation',
              failure: vm.failure,
              onEdited: vm.clearFailure,
              secret: true,
              validator: (value) =>
                  value == _password.text ? null : l10n.passwordMismatch,
            ),
          ] else ...[
            DropdownButtonFormField<String>(
              initialValue: _visibility,
              decoration: InputDecoration(
                labelText: l10n.visibility,
                errorText: fieldError(l10n, vm.failure, 'contact_visibility'),
              ),
              items: [
                DropdownMenuItem(value: 'hidden', child: Text(l10n.hidden)),
                DropdownMenuItem(
                  value: 'deal_contacts',
                  child: Text(l10n.dealContacts),
                ),
                DropdownMenuItem(
                  value: 'all_signed_in',
                  child: Text(l10n.allSignedIn),
                ),
              ],
              onChanged: vm.busy
                  ? null
                  : (value) {
                      if (value != null) setState(() => _visibility = value);
                    },
            ),
            Text(l10n.visibilityHelp),
          ],
          RequestFeedback(error: vm.failure, busy: vm.busy),
          FilledButton(
            onPressed: vm.busy || (_provider && vm.categories == null)
                ? null
                : () => _save(vm),
            child: Text(_registration ? l10n.createAccount : l10n.save),
          ),
          if (!_registration) ...[
            OutlinedButton(
              onPressed: vm.busy
                  ? null
                  : () => context.push('/change-password'),
              child: Text(l10n.changePassword),
            ),
            TextButton(
              onPressed: vm.busy ? null : vm.signOut,
              child: Text(l10n.signOut),
            ),
          ],
        ],
      ),
    );

    return _registration
        ? Scaffold(
            appBar: AppBar(title: Text(l10n.createAccount)),
            body: content,
          )
        : content;
  }
}
