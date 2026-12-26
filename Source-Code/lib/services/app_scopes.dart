import 'package:material_ui/material_ui.dart';
import 'api_service.dart';

/// Provides the API client to every page.
class ApiScope extends InheritedWidget {
  const ApiScope({super.key, required this.api, required super.child});

  final ApiService api;

  static ApiService of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ApiScope>()!.api;

  @override
  bool updateShouldNotify(ApiScope oldWidget) => oldWidget.api != api;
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
