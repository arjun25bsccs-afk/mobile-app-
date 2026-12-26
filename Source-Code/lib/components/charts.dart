import 'package:material_ui/material_ui.dart';
import '../models/salary_models.dart';
import '../styles/colors.dart';
import '../styles/components.dart';
import '../styles/spacing.dart';
import '../utils/formatters.dart';

/// Interactive median trend chart with tap/hover tooltips and screen-reader labels.
class InteractiveTrendChart extends StatefulWidget {
  const InteractiveTrendChart({
    super.key,
    required this.points,
    required this.currency,
    this.height = 240,
  });

  final List<TrendPoint> points;
  final String currency;
  final double height;

  @override
  State<InteractiveTrendChart> createState() => _InteractiveTrendChartState();
}

class _InteractiveTrendChartState extends State<InteractiveTrendChart> {
  int? _selectedIndex;

  @override
  Widget build(BuildContext context) {
    final points = widget.points;
    if (points.length < 2) {
      return const Padding(
        padding: EdgeInsets.all(AppSpacing.lg),
        child: Text('At least two periods with 5+ records are needed to draw a trend.'),
      );
    }
    final selected = _selectedIndex != null && _selectedIndex! < points.length
        ? points[_selectedIndex!]
        : null;
    final values = points.map((p) => p.median).toList();
    final min = values.reduce((a, b) => a < b ? a : b);
    final max = values.reduce((a, b) => a > b ? a : b);
    final pad = (max - min) == 0 ? max * 0.1 : (max - min) * 0.15;
    final low = (min - pad) < 0 ? 0.0 : (min - pad);
    final high = max + pad;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (selected != null)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.navy,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${selected.period}: ${Formatters.currency(selected.median, currency: widget.currency)} median',
                    style: const TextStyle(color: Colors.white, fontSize: 12.5,
                        fontWeight: FontWeight.w700),
                  ),
                ),
                Text('n=${selected.count}',
                    style: const TextStyle(color: Color(0xFF9FC0DA), fontSize: 11.5)),
              ],
            ),
          ),
        SizedBox(
          height: widget.height,
          child: LayoutBuilder(
            builder: (context, constraints) {
              return GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTapDown: (details) {
                  final step = constraints.maxWidth / (points.length - 1);
                  final index = (details.localPosition.dx / step).round().clamp(0, points.length - 1);
                  setState(() => _selectedIndex = index);
                },
                child: CustomPaint(
                  painter: _TrendPainter(
                    points: values,
                    low: low,
                    high: high,
                    selectedIndex: _selectedIndex,
                  ),
                  child: Semantics(
                    label: 'Salary trend chart with ${points.length} periods. '
                        'Use the period list below for accessible values.',
                    child: const SizedBox.expand(),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            for (int i = 0; i < points.length; i++) ...[
              Expanded(
                child: Tooltip(
                  message: '${points[i].period}: '
                      '${Formatters.currency(points[i].median, currency: widget.currency)} '
                      '(n=${points[i].count})',
                  child: InkWell(
                    onTap: () => setState(() => _selectedIndex = i),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Text(
                        points[i].period,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              fontWeight: _selectedIndex == i ? FontWeight.w800 : null,
                              color: _selectedIndex == i ? AppColors.tealDark : null,
                            ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          runSpacing: 6,
          children: [
            for (final point in points)
              Semantics(
                label: '${point.period}, median '
                    '${Formatters.currency(point.median, currency: widget.currency)}, '
                    '${point.count} records',
                child: PillBadge(
                  label: '${point.period} · ${Formatters.currency(point.median, currency: widget.currency, compact: true)}',
                  background: AppColors.teal.withValues(alpha: 0.10),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _TrendPainter extends CustomPainter {
  _TrendPainter({
    required this.points,
    required this.low,
    required this.high,
    required this.selectedIndex,
  });

  final List<double> points;
  final double low;
  final double high;
  final int? selectedIndex;

  @override
  void paint(Canvas canvas, Size size) {
    final left = 8.0;
    final right = size.width - 8;
    final top = 14.0;
    final bottom = size.height - 14;
    final span = (high - low) == 0 ? 1.0 : high - low;
    final stepX = (right - left) / (points.length - 1);

    Offset offset(int index) {
      final y = bottom - ((points[index] - low) / span) * (bottom - top);
      return Offset(left + index * stepX, y);
    }

    final gridPaint = Paint()
      ..color = AppColors.border.withValues(alpha: 0.8)
      ..strokeWidth = 1;
    for (int i = 0; i <= 3; i++) {
      final y = top + (bottom - top) * (i / 3);
      canvas.drawLine(Offset(left, y), Offset(right, y), gridPaint);
    }

    final positions = [for (int i = 0; i < points.length; i++) offset(i)];
    final areaPath = Path()
      ..moveTo(positions.first.dx, bottom)
      ..lineTo(positions.first.dx, positions.first.dy);
    for (int i = 1; i < positions.length; i++) {
      areaPath.lineTo(positions[i].dx, positions[i].dy);
    }
    areaPath
      ..lineTo(positions.last.dx, bottom)
      ..close();
    canvas.drawPath(
      areaPath,
      Paint()..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0x330F9D8A), Color(0x050F9D8A)],
      ).createShader(Rect.fromLTWH(left, top, right - left, bottom - top)),
    );

    final linePath = Path()..moveTo(positions.first.dx, positions.first.dy);
    for (int i = 1; i < positions.length; i++) {
      linePath.lineTo(positions[i].dx, positions[i].dy);
    }
    canvas.drawPath(
      linePath,
      Paint()
        ..color = AppColors.teal
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    for (int i = 0; i < positions.length; i++) {
      final isSelected = selectedIndex == i;
      canvas.drawCircle(
        positions[i],
        isSelected ? 7 : 4.5,
        Paint()..color = isSelected ? AppColors.navy : AppColors.white,
      );
      canvas.drawCircle(
        positions[i],
        isSelected ? 4 : 2.5,
        Paint()..color = isSelected ? AppColors.teal : AppColors.tealDark,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TrendPainter old) =>
      old.points != points || old.selectedIndex != selectedIndex;
}

/// Horizontal grouped bar chart for role/city/experience breakdowns.
class HorizontalBarChart extends StatelessWidget {
  const HorizontalBarChart({
    super.key,
    required this.items,
    required this.currency,
    this.highlightLabel,
  });

  final List<TrendPoint> items;
  final String currency;
  final String? highlightLabel;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const Text('No groups meet the minimum sample threshold.');
    }
    final max = items.map((e) => e.median).reduce((a, b) => a > b ? a : b);
    return Column(
      children: [
        for (final item in items) ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Tooltip(
              message: '${item.period}: '
                  '${Formatters.currency(item.median, currency: currency)} (n=${item.count})',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(item.period,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  fontWeight: item.period == highlightLabel
                                      ? FontWeight.w800
                                      : FontWeight.w600,
                                )),
                      ),
                      Text(
                        Formatters.currency(item.median, currency: currency, compact: true),
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              color: item.period == highlightLabel
                                  ? AppColors.tealDark
                                  : null,
                            ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 40,
                        child: Text('n=${item.count}',
                            textAlign: TextAlign.right,
                            style: Theme.of(context).textTheme.bodySmall),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Container(
                    height: 10,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? AppColors.darkSurfaceAlt
                          : AppColors.canvas,
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: max == 0 ? 0 : (item.median / max).clamp(0.05, 1.0),
                      child: Container(
                        decoration: BoxDecoration(
                          color: item.period == highlightLabel
                              ? AppColors.navy
                              : AppColors.teal,
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Visual IQR range bar from min through p25/median/p75 to max.
class CompensationRangeBar extends StatelessWidget {
  const CompensationRangeBar({
    super.key,
    required this.stats,
    required this.currency,
  });

  final CompensationStats stats;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final span = (stats.max - stats.min).clamp(1.0, double.infinity);
    double factor(double value) => ((value - stats.min) / span).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final iqrLeft = factor(stats.p25) * width;
            final iqrWidth = (factor(stats.p75) - factor(stats.p25)) * width;
            return SizedBox(
              height: 34,
              child: Stack(
                alignment: Alignment.centerLeft,
                children: [
                  Container(
                    height: 8,
                    decoration: BoxDecoration(
                      color: AppColors.teal.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  Positioned(
                    left: iqrLeft,
                    width: iqrWidth.clamp(4, width),
                    child: Container(
                      height: 8,
                      decoration: BoxDecoration(
                        color: AppColors.teal,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  Positioned(
                    left: factor(stats.median) * width - 1.5,
                    child: Container(
                      width: 3,
                      height: 22,
                      decoration: BoxDecoration(
                        color: AppColors.navy,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(Formatters.currency(stats.min, currency: currency, compact: true),
                style: Theme.of(context).textTheme.bodySmall),
            Text('Median ${Formatters.currency(stats.median, currency: currency, compact: true)}',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(color: AppColors.navy)),
            Text(Formatters.currency(stats.max, currency: currency, compact: true),
                style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ],
    );
  }
}
