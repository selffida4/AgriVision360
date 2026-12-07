import 'package:material_ui/material_ui.dart';

import '../../../core/network/api_client.dart';
import '../../../l10n/app_localizations.dart';

String requestError(AppLocalizations l10n, ApiFailure failure) {
  if (failure.code == 'configuration') return l10n.configurationError;
  if (failure.code == 'network') return l10n.connectionFailed;
  if (failure.code == 'invalid_credentials') return l10n.invalidCredentials;
  if (failure.status == 429) return l10n.tooMany;
  if (failure.status == 401) return l10n.sessionExpired;
  if (failure.status == 403) return l10n.forbidden;
  return l10n.genericError;
}

String? fieldError(AppLocalizations l10n, ApiFailure? failure, String field) {
  final message =
      failure?.fields[field] ??
      failure?.fields.entries
          .where((entry) => entry.key.startsWith('$field.'))
          .firstOrNull
          ?.value;
  if (message == null) return null;
  if (message.contains('already') || message.contains('taken')) {
    return l10n.alreadyUsed;
  }
  if (message.contains('required')) return l10n.requiredField;
  return switch (field) {
    'phone' => l10n.invalidPhone,
    'email' => l10n.invalidEmail,
    'current_password' => l10n.wrongPassword,
    'password' when message.contains('different') => l10n.differentPassword,
    'password' when message.contains('confirmation') => l10n.passwordMismatch,
    'password' => l10n.passwordLength,
    'service_categories' => l10n.selectCategory,
    _ => l10n.invalidField,
  };
}

class FormFieldInput extends StatelessWidget {
  const FormFieldInput({
    super.key,
    required this.controller,
    required this.label,
    required this.field,
    this.failure,
    this.onEdited,
    this.validator,
    this.secret = false,
    this.requiredField = true,
    this.keyboardType,
  });

  final TextEditingController controller;
  final String label;
  final String field;
  final ApiFailure? failure;
  final VoidCallback? onEdited;
  final String? Function(String?)? validator;
  final bool secret;
  final bool requiredField;
  final TextInputType? keyboardType;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(labelText: label),
      obscureText: secret,
      autocorrect: !secret,
      enableSuggestions: !secret,
      keyboardType: keyboardType,
      textDirection:
          secret ||
              keyboardType == TextInputType.phone ||
              keyboardType == TextInputType.emailAddress
          ? TextDirection.ltr
          : null,
      forceErrorText: fieldError(l10n, failure, field),
      onChanged: (_) => onEdited?.call(),
      validator: (value) {
        if (requiredField &&
            (value == null ||
                (secret ? value.isEmpty : value.trim().isEmpty))) {
          return l10n.requiredField;
        }
        return validator?.call(value);
      },
    );
  }
}

class FormColumn extends StatelessWidget {
  const FormColumn({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Align(
        alignment: AlignmentDirectional.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 500),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.all(24),
            children: [
              for (final (index, child) in children.indexed) ...[
                if (index > 0) const SizedBox(height: 16),
                child,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class RequestFeedback extends StatelessWidget {
  const RequestFeedback({super.key, this.error, this.busy = false});

  final ApiFailure? error;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final error = this.error;
    if (busy) return const LinearProgressIndicator();
    if (error == null || error.fields.isNotEmpty) {
      return const SizedBox.shrink();
    }
    return Semantics(
      liveRegion: true,
      child: Text(
        requestError(AppLocalizations.of(context), error),
        style: TextStyle(color: Theme.of(context).colorScheme.error),
      ),
    );
  }
}

void showStatus(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
