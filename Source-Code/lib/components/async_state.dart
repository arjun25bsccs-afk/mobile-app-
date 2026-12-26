import 'package:material_ui/material_ui.dart';
import '../styles/colors.dart';
import '../styles/components.dart';
import '../styles/spacing.dart';

class LoadingPanel extends StatelessWidget {
  const LoadingPanel({super.key, this.message = 'Loading aggregated market data...'});

  final String message;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(color: AppColors.teal),
              const SizedBox(height: 16),
              Text(message, style: Theme.of(context).textTheme.bodyMedium),
            ],
          ),
        ),
      );
}

class ApiErrorBanner extends StatelessWidget {
  const ApiErrorBanner({
    super.key,
    required this.message,
    required this.onRetry,
    this.onUseDemo,
  });

  final String message;
  final VoidCallback onRetry;
  final VoidCallback? onUseDemo;

  @override
  Widget build(BuildContext context) => InfoCallout(
        icon: Icons.cloud_off_outlined,
        tone: InfoTone.error,
        message: message,
        action: Wrap(
          spacing: 8,
          children: [
            TextButton(
              onPressed: onRetry,
              child: const Text('Retry'),
            ),
            if (onUseDemo != null)
              TextButton(
                onPressed: onUseDemo,
                child: const Text('Offline demo'),
              ),
          ],
        ),
      );
}

class OfflineDemoBanner extends StatelessWidget {
  const OfflineDemoBanner({super.key, required this.onReconnect});

  final VoidCallback onReconnect;

  @override
  Widget build(BuildContext context) => InfoCallout(
        icon: Icons.science_outlined,
        tone: InfoTone.warning,
        message: 'Showing offline synthetic demonstration figures only. '
            'Start the backend to see live aggregated data.',
        action: TextButton(onPressed: onReconnect, child: const Text('Reconnect')),
      );
}

class EmptyStateCard extends StatelessWidget {
  const EmptyStateCard({
    super.key,
    required this.title,
    required this.message,
    this.icon = Icons.search_off_outlined,
    this.action,
  });

  final String title;
  final String message;
  final IconData icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) => SectionCard(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 38, color: AppColors.tealDark),
            const SizedBox(height: 12),
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 6),
            Text(message,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium),
            if (action != null) ...[
              const SizedBox(height: 16),
              action!,
            ],
          ],
        ),
      );
}
