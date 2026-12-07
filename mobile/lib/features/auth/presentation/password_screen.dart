import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/session_controller.dart';
import '../../../l10n/app_localizations.dart';
import 'form_elements.dart';
import 'form_view_model.dart';

class PasswordScreen extends StatefulWidget {
  const PasswordScreen({super.key, this.recovery = false});

  final bool recovery;

  @override
  State<PasswordScreen> createState() => _PasswordScreenState();
}

class _PasswordScreenState extends State<PasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _current = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();

  @override
  void dispose() {
    for (final controller in [_email, _current, _password, _confirmation]) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<FormViewModel>();
    final l10n = AppLocalizations.of(context);
    final temporary =
        context.watch<SessionController>().account?.mustChangePassword ?? false;

    Future<void> submit() async {
      if (!_form.currentState!.validate()) return;
      final completed = widget.recovery
          ? await vm.recover(_email.text)
          : await vm.changePassword(
              _current.text,
              _password.text,
              _confirmation.text,
            );
      if (context.mounted && completed) {
        showStatus(
          context,
          widget.recovery ? l10n.resetSent : l10n.passwordChanged,
        );
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.recovery ? l10n.passwordRecovery : l10n.changePassword,
        ),
      ),
      body: Form(
        key: _form,
        child: FormColumn(
          children: [
            if (widget.recovery) ...[
              Text(l10n.recoveryHelp),
              FormFieldInput(
                controller: _email,
                label: l10n.email,
                field: 'email',
                failure: vm.failure,
                onEdited: vm.clearFailure,
                keyboardType: TextInputType.emailAddress,
              ),
            ] else ...[
              if (temporary) Text(l10n.temporaryPassword),
              FormFieldInput(
                controller: _current,
                label: l10n.currentPassword,
                field: 'current_password',
                failure: vm.failure,
                onEdited: vm.clearFailure,
                secret: true,
              ),
              FormFieldInput(
                controller: _password,
                label: l10n.newPassword,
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
            ],
            RequestFeedback(error: vm.failure, busy: vm.busy),
            FilledButton(
              onPressed: vm.busy ? null : submit,
              child: Text(
                widget.recovery ? l10n.sendReset : l10n.changePassword,
              ),
            ),
            if (temporary)
              TextButton(
                onPressed: vm.busy ? null : vm.signOut,
                child: Text(l10n.signOut),
              ),
          ],
        ),
      ),
    );
  }
}
