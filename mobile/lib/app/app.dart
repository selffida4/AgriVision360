import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../l10n/app_localizations.dart';
import '../features/activities/data/reminder_coordinator.dart';
import '../features/auth/models/account.dart';
import 'app_router.dart';
import 'session_controller.dart';

class AgriVisionApp extends StatefulWidget {
  const AgriVisionApp({super.key});

  @override
  State<AgriVisionApp> createState() => _AgriVisionAppState();
}

class _AgriVisionAppState extends State<AgriVisionApp>
    with WidgetsBindingObserver {
  late final _session = context.read<SessionController>();
  late final _reminders = context.read<ReminderCoordinator?>();
  String? _key;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _session.addListener(_sessionChanged);
    _reminders?.device.onOpen(_openReminder);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _sessionChanged();
    });
  }

  Future<void> _sessionChanged() async {
    final reminder = _reminders;
    if (reminder == null ||
        (_session.status != SessionStatus.signedOut &&
            _session.status != SessionStatus.signedIn)) {
      return;
    }
    final a = _session.account;
    final owner =
        a != null && a.role == AccountRole.farmer && !a.mustChangePassword
        ? a.id.toString()
        : '';
    final key = '$owner/${_session.language}';
    if (_key == key) return;
    _key = key;
    await reminder.session(owner, _session.language);
    if (mounted && _key == key && owner.isNotEmpty) await _openReminder();
  }

  Future<void> _openReminder() async {
    final a = _session.account;
    if (_session.status != SessionStatus.signedIn ||
        a == null ||
        a.role != AccountRole.farmer ||
        a.mustChangePassword) {
      return;
    }
    final id = await _reminders?.opened();
    if (mounted && id != null && _session.account?.id == a.id) {
      _router.push('/activities/$id');
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        _session.status == SessionStatus.signedIn) {
      _reminders?.refresh();
      _openReminder();
    }
  }

  late final GoRouter _router = createRouter(context.read<SessionController>());

  @override
  Widget build(BuildContext context) {
    final language = context.select(
      (SessionController value) => value.language,
    );
    final locale = Locale(language);

    return MaterialApp.router(
      title: 'AgriVision360',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(locale),
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: _router,
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _session.removeListener(_sessionChanged);
    _reminders?.device.onOpen(null);
    _router.dispose();
    super.dispose();
  }
}
