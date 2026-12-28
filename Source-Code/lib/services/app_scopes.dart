import 'package:material_ui/material_ui.dart';

import '../models/user_profile.dart';
import 'local_salary_engine.dart';

/// Provides the on-device local salary engine to every page.
class EngineScope extends InheritedWidget {
  const EngineScope({
    super.key,
    required this.engine,
    required this.revision,
    required super.child,
  });

  final LocalSalaryEngine engine;
  final int revision;

  static LocalSalaryEngine of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<EngineScope>()!.engine;

  @override
  bool updateShouldNotify(EngineScope oldWidget) =>
      oldWidget.engine != engine || oldWidget.revision != revision;
}

/// Provides named-route navigation to pages inside the shell.
class NavigationScope extends InheritedWidget {
  const NavigationScope({super.key, required this.navigate, required super.child});

  final ValueChanged<String> navigate;

  static ValueChanged<String> of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<NavigationScope>()?.navigate ?? (_) {};

  @override
  bool updateShouldNotify(NavigationScope oldWidget) => false;
}

/// Provides the light/dark theme controller.
class ThemeScope extends InheritedNotifier<ValueNotifier<ThemeMode>> {
  const ThemeScope({
    super.key,
    required ValueNotifier<ThemeMode> themeMode,
    required super.child,
  }) : super(notifier: themeMode);

  static ThemeScope of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ThemeScope>()!;

  @override
  bool updateShouldNotify(ThemeScope oldWidget) => false;
}

/// Provides the local profile preferences to the shell.
class ProfileScope extends InheritedWidget {
  const ProfileScope({
    super.key,
    required this.profile,
    required super.child,
  });

  final UserProfile profile;

  static ProfileScope of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ProfileScope>()!;

  static ProfileScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ProfileScope>();

  @override
  bool updateShouldNotify(ProfileScope oldWidget) =>
      oldWidget.profile != profile;
}
