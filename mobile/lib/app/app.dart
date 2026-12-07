import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../l10n/app_localizations.dart';
import 'app_router.dart';
import 'session_controller.dart';

class AgriVisionApp extends StatefulWidget {
  const AgriVisionApp({super.key});

  @override
  State<AgriVisionApp> createState() => _AgriVisionAppState();
}

class _AgriVisionAppState extends State<AgriVisionApp> {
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
    _router.dispose();
    super.dispose();
  }
}
