import 'package:material_ui/material_ui.dart';
import '../services/app_scopes.dart';
import '../styles/colors.dart';
import '../styles/components.dart';
import '../styles/routes.dart';
import '../styles/spacing.dart';

/// Responsive landing page introducing anonymous salary benchmarking.
class LandingPage extends StatelessWidget {
  const LandingPage({super.key, this.onNavigate});

  final ValueChanged<String>? onNavigate;

  @override
  Widget build(BuildContext context) {
    final navigate = onNavigate ?? NavigationScope.of(context);
    final width = MediaQuery.sizeOf(context).width;
    final isCompact = width < 720;
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Hero(isCompact: isCompact, onNavigate: navigate),
          Padding(
            padding: EdgeInsets.all(isCompact ? AppSpacing.md : AppSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionHeading(
                  title: 'Know your market value',
                  subtitle:
                      'Compare compensation by role, city and experience without revealing who you are.',
                ),
                const SizedBox(height: AppSpacing.lg),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final cols = constraints.maxWidth < 640
                        ? 1
                        : constraints.maxWidth < 1050
                            ? 2
                            : 3;
                    return GridBuilder(
                      count: cols,
                      children: [
                        _FeatureCard(
                          icon: Icons.verified_user_outlined,
                          title: 'Anonymous by design',
                          body: 'Share base, bonus and equity with no name, email or employer field. '
                              'Aggregates only — individual records are never exposed.',
                        ),
                        _FeatureCard(
                          icon: Icons.insights_outlined,
                          title: 'Real market ranges',
                          body: 'See minimum, 25th, median, 75th and maximum total compensation '
                              'with sample counts and a minimum five-record threshold.',
                        ),
                        _FeatureCard(
                          icon: Icons.trending_up_outlined,
                          title: 'Trends that support decisions',
                          body: 'Track monthly and quarterly movement to prepare for appraisals, '
                              'promotions and new job offers with confidence.',
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: AppSpacing.xl),
                SectionCard(
                  color: dark ? AppColors.darkSurfaceAlt : AppColors.tealSoft,
                  borderColor: AppColors.teal.withValues(alpha: 0.25),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final twoCol = constraints.maxWidth >= 820;
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                PillBadge(
                                  label: 'Salary benchmarking introduction',
                                  icon: Icons.school_outlined,
                                  background: AppColors.navy.withValues(alpha: 0.1),
                                  foreground: dark
                                      ? AppColors.teal
                                      : AppColors.navy,
                                ),
                                const SizedBox(height: 12),
                                Text('How benchmarking works',
                                    style: theme.textTheme.headlineSmall),
                                const SizedBox(height: 8),
                                Text(
                                  'Filter by role, city, experience, company size and currency. '
                                  'Every figure is calculated from aggregated submissions, with '
                                  'currencies kept strictly separate and small samples suppressed.',
                                  style: theme.textTheme.bodyMedium,
                                ),
                                const SizedBox(height: 14),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    '1. Share anonymously',
                                    '2. Explore benchmark ranges',
                                    '3. Plan your negotiation',
                                  ]
                                      .map((step) => PillBadge(
                                            label: step,
                                            icon: Icons.check_circle_outline,
                                          ))
                                      .toList(),
                                ),
                              ],
                            ),
                          ),
                          if (twoCol) ...[
                            const SizedBox(width: AppSpacing.xl),
                            SizedBox(
                              width: 300,
                              child: _BenchmarkPreview(
                                onNavigate: navigate,
                                dark: dark,
                              ),
                            ),
                          ],
                        ],
                      );
                    },
                  ),
                ),
                if (!isCompact) ...[
                  const SizedBox(height: AppSpacing.xl),
                  SectionCard(
                    color: AppColors.navy,
                    child: Row(
                      children: [
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Ready to find where you stand?',
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 21,
                                      fontWeight: FontWeight.w700)),
                              SizedBox(height: 6),
                              Text(
                                'Start with your own anonymous submission or explore dashboard '
                                'aggregates and negotiation guidance.',
                                style: TextStyle(color: Color(0xFFBBD1E6), fontSize: 13.5),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 20),
                        FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.teal,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () => navigate(AppRoutes.share),
                          child: const Text('Share my salary'),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          _Footer(onNavigate: navigate),
        ],
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({
    required this.isCompact,
    required this.onNavigate,
  });

  final bool isCompact;
  final ValueChanged<String> onNavigate;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.navy, AppColors.navySoft],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: EdgeInsets.symmetric(
              horizontal: isCompact ? AppSpacing.md : AppSpacing.xl,
              vertical: isCompact ? AppSpacing.xl : AppSpacing.xxl + 12),
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: AppSpacing.maxContentWidth),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final row = constraints.maxWidth >= 1000;
                  final showNav = constraints.maxWidth >= 880;
                  final showCta = constraints.maxWidth >= 460;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(9),
                            decoration: BoxDecoration(
                                color: AppColors.teal,
                                borderRadius: BorderRadius.circular(11)),
                            child: const Icon(Icons.bar_chart_rounded,
                                color: Colors.white, size: 20),
                          ),
                          const SizedBox(width: 10),
                          const Flexible(
                            child: Text('PayLens',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 19,
                                    fontWeight: FontWeight.w800)),
                          ),
                          const Spacer(),
                          if (showNav) ...[
                            TextButton(
                              onPressed: () => onNavigate(AppRoutes.dashboard),
                              child: const Text('Dashboard',
                                  style: TextStyle(color: Color(0xFFD5E6F5))),
                            ),
                            TextButton(
                              onPressed: () => onNavigate(AppRoutes.benchmark),
                              child: const Text('Benchmarks',
                                  style: TextStyle(color: Color(0xFFD5E6F5))),
                            ),
                            TextButton(
                              onPressed: () => onNavigate(AppRoutes.negotiation),
                              child: const Text('Negotiation',
                                  style: TextStyle(color: Color(0xFFD5E6F5))),
                            ),
                          ],
                          if (showCta) ...[
                            const SizedBox(width: 8),
                            FilledButton(
                              style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.teal,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 12)),
                              onPressed: () => onNavigate(AppRoutes.share),
                              child: const Text('Get started'),
                            ),
                          ],
                        ],
                      ),
                      SizedBox(height: isCompact ? 36 : 56),
                      row
                          ? Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Expanded(child: _HeroCopy(onNavigate: onNavigate)),
                                const SizedBox(width: 40),
                                const SizedBox(width: 360, child: _HeroVisual()),
                              ],
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _HeroCopy(onNavigate: onNavigate),
                                const SizedBox(height: 32),
                                const _HeroVisual(),
                              ],
                            ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HeroCopy extends StatelessWidget {
  const _HeroCopy({required this.onNavigate});

  final ValueChanged<String> onNavigate;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.teal.withValues(alpha: 0.18),
            borderRadius: BorderRadius.circular(100),
            border: Border.all(color: AppColors.teal.withValues(alpha: 0.4)),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.lock_outline, color: Color(0xFF65E0CE), size: 14),
              SizedBox(width: 6),
              Flexible(
                child: Text('Anonymous salary intelligence for professionals',
                    style: TextStyle(color: Color(0xFFBDF5EC), fontSize: 11.5,
                        fontWeight: FontWeight.w600)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          'Know what you should earn.',
          style: TextStyle(color: Colors.white, fontSize: 40, fontWeight: FontWeight.w800,
              height: 1.12, letterSpacing: -1),
        ),
        const SizedBox(height: 12),
        const Text(
          'Benchmark compensation by role, city and experience. Share your pay anonymously, '
          'see where you stand, and walk into your next appraisal or offer prepared.',
          style: TextStyle(color: Color(0xFFC4D8EC), fontSize: 15.5, height: 1.6),
        ),
        const SizedBox(height: 26),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            PrimaryButton(
              label: 'Explore benchmark',
              icon: Icons.analytics_outlined,
              onPressed: () => onNavigate(AppRoutes.benchmark),
            ),
            FilledButton.tonal(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white.withValues(alpha: 0.12),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              ),
              onPressed: () => onNavigate(AppRoutes.share),
              child: const Text('Share salary anonymously'),
            ),
          ],
        ),
        const SizedBox(height: 22),
        const Row(
          children: [
            Icon(Icons.shield_outlined, color: AppColors.teal, size: 16),
            SizedBox(width: 7),
            Expanded(
              child: Text('No names · No emails · No company identifiers',
                  style: TextStyle(color: Color(0xFFA8C5DF), fontSize: 12.5)),
            ),
          ],
        ),
      ],
    );
  }
}

class _HeroVisual extends StatelessWidget {
  const _HeroVisual();

  @override
  Widget build(BuildContext context) {
    final bars = [
      ('Bengaluru', 0.92, '₹24.6L'),
      ('Hyderabad', 0.76, '₹20.3L'),
      ('Mumbai', 0.84, '₹22.4L'),
      ('Pune', 0.66, '₹17.6L'),
    ];
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.insights, color: Color(0xFF65E0CE), size: 18),
              SizedBox(width: 8),
              Expanded(
                child: Text('Median total compensation',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: Colors.white, fontSize: 13.5,
                        fontWeight: FontWeight.w700)),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text('Senior Software Engineer · 3-5 years · Synthetic demo',
              style: TextStyle(color: Color(0xFF9FC0DA), fontSize: 11)),
          const SizedBox(height: 20),
          for (final item in bars) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  SizedBox(width: 84,
                      child: Text(item.$1,
                          style: const TextStyle(color: Color(0xFFD5E6F5), fontSize: 12))),
                  Expanded(
                    child: Container(
                      height: 12,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: item.$2,
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                                colors: [AppColors.teal, Color(0xFF4FD4C1)]),
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(width: 56,
                      child: Text(item.$3,
                          textAlign: TextAlign.right,
                          style: const TextStyle(color: Colors.white,
                              fontSize: 12, fontWeight: FontWeight.w700))),
                ],
              ),
            ),
          ],
          const Divider(color: Color(0xFF2C4C71), height: 1),
          const SizedBox(height: 10),
          const Text('Demonstration figures are synthetic and anonymised.',
              style: TextStyle(color: Color(0xFF91B2D0), fontSize: 10.5)),
        ],
      ),
    );
  }
}

class _BenchmarkPreview extends StatelessWidget {
  const _BenchmarkPreview({required this.onNavigate, required this.dark});

  final ValueChanged<String> onNavigate;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DataOriginBadge(isSynthetic: true),
          const SizedBox(height: 12),
          Text('Sample benchmark', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 4),
          Text('Product Manager · Bengaluru · 6-9 years',
              style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 14),
          _RangeRow('25th percentile', '₹26.2L', 0.35, dark),
          _RangeRow('Median', '₹31.8L', 0.58, dark),
          _RangeRow('75th percentile', '₹39.4L', 0.82, dark),
          const SizedBox(height: 14),
          SecondaryButton(
              label: 'Run your benchmark',
              icon: Icons.arrow_forward,
              onPressed: () => onNavigate(AppRoutes.benchmark)),
        ],
      ),
    );
  }
}

class _RangeRow extends StatelessWidget {
  const _RangeRow(this.label, this.value, this.factor, this.dark);

  final String label;
  final String value;
  final double factor;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(child: Text(label, style: Theme.of(context).textTheme.bodyMedium)),
          Text(value, style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(width: 10),
          Container(
            width: 52,
            height: 8,
            decoration: BoxDecoration(
              color: dark ? AppColors.darkSurfaceAlt : AppColors.canvas,
              borderRadius: BorderRadius.circular(4),
            ),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: factor,
              child: Container(
                  decoration: BoxDecoration(
                      color: AppColors.teal, borderRadius: BorderRadius.circular(4))),
            ),
          ),
        ],
      ),
    );
  }
}

class _FeatureCard extends StatelessWidget {
  const _FeatureCard({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: AppColors.teal.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: AppColors.teal, size: 20),
          ),
          const SizedBox(height: 14),
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(body, style: Theme.of(context).textTheme.bodyMedium),
        ],
      ),
    );
  }
}

/// Responsive grid that adapts column count without external dependencies.
class GridBuilder extends StatelessWidget {
  const GridBuilder({super.key, required this.count, required this.children});

  final int count;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final gap = AppSpacing.md;
        final itemWidth = (constraints.maxWidth - gap * (count - 1)) / count;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [for (final child in children) SizedBox(width: itemWidth, child: child)],
        );
      },
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({required this.onNavigate});

  final ValueChanged<String> onNavigate;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      color: dark ? AppColors.darkSurface : AppColors.navy,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('PayLens · Career Specific Applications',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14)),
            const SizedBox(height: 6),
            const Text(
              'Anonymous compensation benchmarking for professionals. '
              'Synthetic demonstration records are labelled and never represent verified real salaries.',
              style: TextStyle(color: Color(0xFFA8C5DF), fontSize: 12, height: 1.5),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 16,
              children: [
                for (final item in AppNavigation.items)
                  InkWell(
                    onTap: () => onNavigate(item.route),
                    child: Text(item.label,
                        style: const TextStyle(color: Color(0xFF7FD7C9), fontSize: 12)),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

}
