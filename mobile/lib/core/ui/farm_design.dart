import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Palette sampled from the owner's M09 and M12 references.
abstract final class FieldPalette {
  static const canvas = Color(0xfff4f7f3),
      forest = Color(0xff1b5034),
      action = Color(0xff286a40),
      ink = Color(0xff193d27),
      muted = Color(0xff607267),
      line = Color(0xffdce5da),
      wash = Color(0xffe8efe6),
      badge = Color(0xffddedd6),
      leaf = Color(0xff38694d);
  static const scheduled = (Color(0xff326a99), Color(0xffe7effa));
  static const completed = (Color(0xff317548), Color(0xffe6f1e4));
  static const cancelled = (Color(0xffa34a40), Color(0xfffaeae6));
  static const postponed = (Color(0xff795713), Color(0xfffff3d8));
}

AppBar farmBar(BuildContext c, String title, {List<Widget>? actions}) => AppBar(
  toolbarHeight: 54,
  backgroundColor: FieldPalette.canvas,
  foregroundColor: FieldPalette.ink,
  titleSpacing: 4,
  title: Text(
    title,
    style: Theme.of(c).textTheme.titleLarge?.copyWith(color: FieldPalette.ink),
  ),
  actions: actions,
  bottom: const PreferredSize(
    preferredSize: Size.fromHeight(1),
    child: Padding(
      padding: EdgeInsets.symmetric(horizontal: 20),
      child: Divider(height: 1, color: FieldPalette.line),
    ),
  ),
);

class FarmPrimaryAction extends StatelessWidget {
  const FarmPrimaryAction(
    this.label, {
    super.key,
    required this.icon,
    required this.onPressed,
  });
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  @override
  Widget build(BuildContext c) => SafeArea(
    top: false,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      child: FilledButton.icon(
        onPressed: onPressed,
        icon: Icon(icon),
        label: Text(label, textAlign: TextAlign.center),
      ),
    ),
  );
}

abstract final class FarmMotion {
  static const press = Duration(milliseconds: 125);
  static const content = Duration(milliseconds: 220);
  static const page = Duration(milliseconds: 240);
  static const curve = Curves.easeOutCubic;
  static Duration duration(BuildContext c, Duration value) =>
      MediaQuery.disableAnimationsOf(c) ? Duration.zero : value;
}

/// Local Material defaults for screens included in the Stage 2 visual review.
class FarmDesign extends StatelessWidget {
  const FarmDesign({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
    );
    return Theme(
      data: base.copyWith(
        scaffoldBackgroundColor: FieldPalette.canvas,
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            minimumSize: const Size(48, 52),
            backgroundColor: FieldPalette.action,
            foregroundColor: Colors.white,
            shape: shape,
            animationDuration: FarmMotion.duration(context, FarmMotion.press),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.primaryDark,
            minimumSize: const Size(48, 48),
            shape: shape,
            animationDuration: FarmMotion.duration(context, FarmMotion.press),
          ),
        ),
      ),
      child: child,
    );
  }
}

class FarmPanel extends StatelessWidget {
  const FarmPanel({super.key, required this.child, this.highlight = false});
  final Widget child;
  final bool highlight;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: highlight ? FieldPalette.forest : Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(
        color: highlight ? FieldPalette.forest : FieldPalette.line,
      ),
    ),
    child: Padding(padding: AppSpacing.screenPadding, child: child),
  );
}

class FarmNotice extends StatelessWidget {
  const FarmNotice(
    this.message, {
    super.key,
    required this.icon,
    this.action,
    this.onAction,
  });
  final String message;
  final IconData icon;
  final String? action;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: FarmPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.inkSecondary),
          const SizedBox(height: 8),
          Text(message),
          if (action != null)
            TextButton(onPressed: onAction, child: Text(action!)),
        ],
      ),
    ),
  );
}

class FarmReveal extends StatelessWidget {
  const FarmReveal({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: FarmMotion.duration(context, FarmMotion.content),
    switchInCurve: FarmMotion.curve,
    child: child,
  );
}
