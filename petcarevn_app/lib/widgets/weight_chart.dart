import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/pet_models.dart';
import '../theme/petcare_colors.dart';
import '../theme/petcare_typography.dart';

/// Smooth, minimal weight line chart in Calming Teal.
class PetWeightChart extends StatelessWidget {
  const PetWeightChart({
    super.key,
    required this.entries,
    this.height = 148,
  });

  final List<WeightEntry> entries;
  final double height;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final colors = context.colors;

    if (entries.isEmpty) {
      return SizedBox(
        height: height,
        child: Center(
          child: Text(
            'Chưa có dữ liệu cân nặng',
            style: PetCareTypography.bodySm.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ),
      );
    }

    final displayEntries =
        entries.length > 6 ? entries.sublist(entries.length - 6) : entries;

    return Column(
      children: [
        SizedBox(
          height: height,
          width: double.infinity,
          child: CustomPaint(
            painter: _WeightChartPainter(
              entries: displayEntries,
              lineColor: semantic.calmingTeal,
              gridColor: colors.outlineVariant,
              dotFill: colors.surface,
              labelColor: colors.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: displayEntries.map((entry) {
            final d = entry.date.day.toString().padLeft(2, '0');
            final m = entry.date.month.toString().padLeft(2, '0');
            return Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '$d/$m',
                  style: PetCareTypography.monoSm.copyWith(
                    fontSize: 10.5,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}

class _WeightChartPainter extends CustomPainter {
  _WeightChartPainter({
    required this.entries,
    required this.lineColor,
    required this.gridColor,
    required this.dotFill,
    required this.labelColor,
  });

  final List<WeightEntry> entries;
  final Color lineColor;
  final Color gridColor;
  final Color dotFill;
  final Color labelColor;

  @override
  void paint(Canvas canvas, Size size) {
    const topPad = 24.0;
    const bottomPad = 14.0;
    const sidePad = 12.0;

    final chartHeight = size.height - topPad - bottomPad;
    final chartWidth = size.width - sidePad * 2;

    final values = entries.map((e) => e.weightKg).toList();
    final minVal = values.reduce(math.min);
    final maxVal = values.reduce(math.max);
    final span = math.max(maxVal - minVal, 0.8);
    final lowerBound = math.max(0.0, minVal - span * 0.25);
    final upperBound = maxVal + span * 0.25;
    final range = upperBound - lowerBound;

    // Soft horizontal guide lines
    final gridPaint = Paint()
      ..color = gridColor.withValues(alpha: 0.6)
      ..strokeWidth = 1;
    for (var i = 0; i <= 2; i++) {
      final y = topPad + (chartHeight / 2) * i;
      canvas.drawLine(
        Offset(sidePad, y),
        Offset(size.width - sidePad, y),
        gridPaint,
      );
    }

    final points = <Offset>[];
    for (var i = 0; i < entries.length; i++) {
      final t = entries.length == 1 ? 0.5 : i / (entries.length - 1);
      final x = sidePad + chartWidth * t;
      final norm = (entries[i].weightKg - lowerBound) / range;
      final y = topPad + chartHeight * (1 - norm);
      points.add(Offset(x, y));
    }

    if (points.length >= 2) {
      final linePath = Path()..moveTo(points.first.dx, points.first.dy);
      for (var i = 0; i < points.length - 1; i++) {
        final p0 = points[i];
        final p1 = points[i + 1];
        final controlX = (p0.dx + p1.dx) / 2;
        linePath.cubicTo(controlX, p0.dy, controlX, p1.dy, p1.dx, p1.dy);
      }

      final fillPath = Path.from(linePath)
        ..lineTo(points.last.dx, topPad + chartHeight)
        ..lineTo(points.first.dx, topPad + chartHeight)
        ..close();

      final fillPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            lineColor.withValues(alpha: 0.20),
            lineColor.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromLTWH(0, topPad, size.width, chartHeight));
      canvas.drawPath(fillPath, fillPaint);

      final strokePaint = Paint()
        ..color = lineColor
        ..strokeWidth = 2.6
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;
      canvas.drawPath(linePath, strokePaint);
    }

    final outerDot = Paint()..color = lineColor;
    final innerDot = Paint()..color = dotFill;

    for (var i = 0; i < points.length; i++) {
      final pt = points[i];
      final isLast = i == points.length - 1;
      canvas.drawCircle(pt, isLast ? 5.5 : 4.2, outerDot);
      canvas.drawCircle(pt, isLast ? 2.8 : 2.1, innerDot);

      // Value label above each point (or first & last when crowded)
      if (isLast || i == 0 || entries.length <= 5) {
        final textPainter = TextPainter(
          text: TextSpan(
            text: entries[i].weightKg.toStringAsFixed(1).replaceAll('.', ','),
            style: PetCareTypography.monoSm.copyWith(
              fontSize: 10.5,
              fontWeight: isLast ? FontWeight.w700 : FontWeight.w500,
              color: isLast ? lineColor : labelColor,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();

        final dx = (pt.dx - textPainter.width / 2).clamp(
          0.0,
          size.width - textPainter.width,
        );
        textPainter.paint(canvas, Offset(dx, pt.dy - 20));
      }
    }
  }

  @override
  bool shouldRepaint(covariant _WeightChartPainter oldDelegate) {
    return oldDelegate.entries != entries ||
        oldDelegate.lineColor != lineColor ||
        oldDelegate.gridColor != gridColor;
  }
}
