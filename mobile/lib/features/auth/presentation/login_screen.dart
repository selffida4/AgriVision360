import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/session_controller.dart';
import '../../../l10n/app_localizations.dart';
import 'form_elements.dart';
import 'form_view_model.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _identifier = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _identifier.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final vm = context.watch<FormViewModel>();
    final session = context.watch<SessionController>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('AgriVision360'),
        actions: [
          TextButton(
            onPressed: () =>
                session.selectLanguage(session.language == 'en' ? 'ur' : 'en'),
            child: Text(session.language == 'en' ? 'اردو' : 'English'),
          ),
        ],
      ),
      body: Form(
        key: _form,
        child: FormColumn(
          children: [
            const Icon(Icons.agriculture_rounded, size: 48),
            Text(
              l10n.signIn,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            FormFieldInput(
              controller: _identifier,
              label: l10n.phoneEmail,
              field: 'identifier',
              failure: vm.failure,
              onEdited: vm.clearFailure,
              keyboardType: TextInputType.emailAddress,
            ),
            FormFieldInput(
              controller: _password,
              label: l10n.password,
              field: 'password',
              failure: vm.failure,
              onEdited: vm.clearFailure,
              secret: true,
            ),
            RequestFeedback(error: vm.failure, busy: vm.busy),
            FilledButton(
              onPressed: vm.busy
                  ? null
                  : () {
                      if (_form.currentState!.validate()) {
                        vm.signIn(_identifier.text, _password.text);
                      }
                    },
              child: Text(l10n.signIn),
            ),
            TextButton(
              onPressed: () => context.push('/recovery'),
              child: Text(l10n.forgotPassword),
            ),
            OutlinedButton(
              onPressed: () => context.push('/register'),
              child: Text(l10n.createAccount),
            ),
          ],
        ),
      ),
    );
  }
}
