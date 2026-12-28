import 'package:material_ui/material_ui.dart';
import '../services/app_scopes.dart';
import '../styles/colors.dart';
import '../styles/routes.dart';
import '../styles/spacing.dart';

/// Responsive application shell: sidebar on wide screens, bottom navigation on mobile.
class AppShell extends StatelessWidget {
  const AppShell({
    super.key,
    required this.currentRoute,
    required this.child,
    required this.onNavigate,
    this.onToggleTheme,
    this.isDark = false,
  });

  final String currentRoute;
  final Widget child;
  final ValueChanged<String> onNavigate;
  final VoidCallback? onToggleTheme;
  final bool isDark;

  static const List<String> _mobilePrimary = [
    AppRoutes.home,
    AppRoutes.dashboard,
    AppRoutes.share,
    AppRoutes.benchmark,
  ];

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isWide = width >= 1024;
    final isTablet = width >= 720 && !isWide;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: isWide
          ? Row(
              children: [
                _Sidebar(
                  currentRoute: currentRoute,
                  onNavigate: onNavigate,
                  onToggleTheme: onToggleTheme,
                  isDark: isDark,
                ),
                Expanded(child: _ContentArea(child: child)),
              ],
            )
          : isTablet
              ? Row(
                  children: [
                    NavigationRail(
                      selectedIndex: _indexFor(currentRoute),
                      onDestinationSelected: (index) =>
                          onNavigate(AppNavigation.items[index].route),
                      backgroundColor:
                          isDark ? AppColors.darkSurface : AppColors.white,
                      indicatorColor: AppColors.tealSoft,
                      labelType: NavigationRailLabelType.all,
                      selectedIconTheme: const IconThemeData(color: AppColors.tealDark),
                      selectedLabelTextStyle: TextStyle(
                          color: isDark ? AppColors.darkInk : AppColors.navy,
                          fontSize: 11,
                          fontWeight: FontWeight.w700),
                      leading: const Padding(
                        padding: EdgeInsets.only(top: 16, bottom: 8),
                        child: _BrandMark(compact: true),
                      ),
                      destinations: [
                        for (final item in AppNavigation.items)
                          NavigationRailDestination(
                            icon: Icon(item.icon),
                            label: Text(item.label),
                          ),
                      ],
                    ),
                    const VerticalDivider(width: 1),
                    Expanded(child: _ContentArea(child: child)),
                  ],
                )
              : Scaffold(
                  appBar: _MobileAppBar(
                    currentRoute: currentRoute,
                    onNavigate: onNavigate,
                    onToggleTheme: onToggleTheme,
                    isDark: isDark,
                  ),
                  bottomNavigationBar: _MobileBottomBar(
                    currentRoute: currentRoute,
                    onNavigate: onNavigate,
                  ),
                  body: SafeArea(
                    top: false,
                    child: _ContentArea(child: child),
                  ),
                ),
    );
  }

  static int _indexFor(String route) {
    final index = AppNavigation.items.indexWhere((item) => item.route == route);
    return index < 0 ? 0 : index;
  }
}

class _ContentArea extends StatelessWidget {
  const _ContentArea({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSpacing.maxContentWidth),
          child: child,
        ),
      ),
    );
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark({this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppColors.teal,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.bar_chart_rounded, color: Colors.white, size: 20),
        ),
        if (!compact) ...[
          const SizedBox(width: 10),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('PayLens',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3)),
                Text('Career Specific Applications',
                    style: TextStyle(color: Color(0xFF9FC0DA), fontSize: 9.5)),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({
    required this.currentRoute,
    required this.onNavigate,
    required this.onToggleTheme,
    required this.isDark,
  });

  final String currentRoute;
  final ValueChanged<String> onNavigate;
  final VoidCallback? onToggleTheme;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: AppSpacing.sidebarWidth,
      color: AppColors.navy,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: _BrandMark(),
            ),
            const Divider(color: Color(0xFF1F3A5C), height: 1),
            const SizedBox(height: 12),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  for (final item in AppNavigation.items)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: _SidebarTile(
                        item: item,
                        selected: currentRoute == item.route,
                        onTap: () => onNavigate(item.route),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _ProfileCard(
                    onNavigate: onNavigate,
                    currentRoute: currentRoute,
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.navySoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.shield_outlined, color: AppColors.teal, size: 18),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '100% anonymous — No employer or identity collected',
                            style: TextStyle(color: Color(0xFFCFE0F0), fontSize: 11, height: 1.4),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (onToggleTheme != null) ...[
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: onToggleTheme,
                      icon: Icon(isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                          size: 16),
                      label: Text(isDark ? 'Light theme' : 'Dark theme'),
                      style: TextButton.styleFrom(
                          foregroundColor: const Color(0xFFBBD1E6), minimumSize: const Size(0, 36)),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SidebarTile extends StatelessWidget {
  const _SidebarTile({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final AppNavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? AppColors.teal.withValues(alpha: 0.2) : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            child: Row(
              children: [
                Icon(item.icon,
                    size: 20, color: selected ? AppColors.teal : const Color(0xFFB5C9DF)),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    item.label,
                    style: TextStyle(
                      color: selected ? Colors.white : const Color(0xFFC2D4E7),
                      fontSize: 13.5,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ),
                if (selected)
                  Container(width: 4, height: 18, decoration: BoxDecoration(
                    color: AppColors.teal, borderRadius: BorderRadius.circular(4))),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({required this.onNavigate, required this.currentRoute});

  final ValueChanged<String> onNavigate;
  final String currentRoute;

  @override
  Widget build(BuildContext context) {
    final scope = ProfileScope.maybeOf(context);
    final profile = scope?.profile;
    final name = profile?.displayName ?? 'Guest';
    final initials = profile?.initials ?? 'G';
    final selected = currentRoute == AppRoutes.profile;
    return Material(
      color: selected ? AppColors.teal.withValues(alpha: 0.2) : AppColors.navySoft,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => onNavigate(AppRoutes.profile),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: AppColors.teal,
                child: Text(initials,
                    style: const TextStyle(
                        color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w700)),
                    const Text('Local profile · on device',
                        style: TextStyle(color: Color(0xFF9FC0DA), fontSize: 10.5)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: Color(0xFF9FC0DA), size: 18),
            ],
          ),
        ),
      ),
    );
  }
}

class _MobileAppBar extends StatelessWidget implements PreferredSizeWidget {
  const _MobileAppBar({
    required this.currentRoute,
    required this.onNavigate,
    required this.onToggleTheme,
    required this.isDark,
  });

  final String currentRoute;
  final ValueChanged<String> onNavigate;
  final VoidCallback? onToggleTheme;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final current = AppNavigation.items
        .firstWhere((e) => e.route == currentRoute,
            orElse: () => AppNavigation.items.first);
    return AppBar(
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
                color: AppColors.teal, borderRadius: BorderRadius.circular(9)),
            child: const Icon(Icons.bar_chart_rounded, color: Colors.white, size: 17),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Text(current.route == AppRoutes.home ? 'PayLens' : current.label,
                overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
      actions: [
        if (onToggleTheme != null)
          IconButton(
            tooltip: isDark ? 'Switch to light theme' : 'Switch to dark theme',
            onPressed: onToggleTheme,
            icon: Icon(isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
          ),
        IconButton(
          tooltip: 'Profile',
          onPressed: () => onNavigate(AppRoutes.profile),
          icon: Icon(currentRoute == AppRoutes.profile
              ? Icons.person
              : Icons.person_outline),
        ),
        PopupMenuButton<String>(
          tooltip: 'All pages',
          icon: const Icon(Icons.menu_rounded),
          onSelected: onNavigate,
          itemBuilder: (_) => [
            for (final item in AppNavigation.items)
              PopupMenuItem<String>(
                value: item.route,
                child: Row(
                  children: [
                    Icon(item.icon, size: 18,
                        color: item.route == currentRoute ? AppColors.tealDark : null),
                    const SizedBox(width: 10),
                    Text(item.label),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(width: 4),
      ],
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}

class _MobileBottomBar extends StatelessWidget {
  const _MobileBottomBar({
    required this.currentRoute,
    required this.onNavigate,
  });

  final String currentRoute;
  final ValueChanged<String> onNavigate;

  @override
  Widget build(BuildContext context) {
    final isMoreActive = !AppShell._mobilePrimary.contains(currentRoute);
    return NavigationBar(
      height: 68,
      onDestinationSelected: (index) {
        if (index < AppShell._mobilePrimary.length) {
          onNavigate(AppShell._mobilePrimary[index]);
        } else {
          _showMoreSheet(context, onNavigate);
        }
      },
      selectedIndex: isMoreActive
          ? AppShell._mobilePrimary.length
          : AppShell._mobilePrimary.indexOf(currentRoute),
      destinations: [
        const NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Home'),
        const NavigationDestination(icon: Icon(Icons.dashboard_outlined), label: 'Dashboard'),
        const NavigationDestination(
            icon: Icon(Icons.add_circle_outline), label: 'Share'),
        const NavigationDestination(icon: Icon(Icons.analytics_outlined), label: 'Benchmark'),
        NavigationDestination(
            icon: Icon(isMoreActive ? Icons.more_horiz : Icons.more_horiz_outlined),
            label: 'More'),
      ],
    );
  }

  void _showMoreSheet(BuildContext context, ValueChanged<String> onNavigate) {
    final extra = AppNavigation.items
        .where((item) => !AppShell._mobilePrimary.contains(item.route))
        .toList();
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('More tools', style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 12),
              for (final item in extra)
                ListTile(
                  leading: Icon(item.icon, color: AppColors.tealDark),
                  title: Text(item.label),
                  trailing: const Icon(Icons.chevron_right),
                  selected: item.route == currentRoute,
                  onTap: () {
                    Navigator.pop(context);
                    onNavigate(item.route);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}
