import 'dart:math' as math;

import 'package:dobrak_mandiri_app/core/theme/app_theme.dart';
import 'package:dobrak_mandiri_app/core/utils/currency_formatter.dart';
import 'package:dobrak_mandiri_app/data/models/sales_report.dart';
import 'package:flutter/material.dart';

/// Grafik garis tren pendapatan adaptif tema terang/gelap menggunakan CustomPainter.
class RevenueLineChart extends StatelessWidget {
  final List<SalesChartBucket> buckets;
  final Color? lineColor;
  final double height;

  const RevenueLineChart({
    super.key,
    required this.buckets,
    this.lineColor,
    this.height = 175,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    final resolvedLineColor = lineColor ?? c.brandText;

    if (buckets.isEmpty) {
      return SizedBox(
        height: height,
        child: Center(
          child: Text(
            'Belum ada data grafik untuk periode ini.',
            style: TextStyle(color: c.mutedInk),
          ),
        ),
      );
    }

    double maxRevenue = 0;
    double totalRevenue = 0;
    for (final b in buckets) {
      totalRevenue += b.revenue;
      if (b.revenue > maxRevenue) {
        maxRevenue = b.revenue;
      }
    }

    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final topPadding = 22.0 * textScale.clamp(1.0, 1.4);
    const bottomPadding = 10.0;
    final minSlotWidth = textScale > 1.3 ? 58.0 : 44.0;
    final hasData = maxRevenue > 0;

    return Semantics(
      container: true,
      label:
          'Grafik garis tren pendapatan berisi ${buckets.length} periode, '
          'total ${CurrencyFormatter.formatRupiah(totalRevenue)}, '
          'puncak ${CurrencyFormatter.formatRupiah(maxRevenue)}.',
      child: ExcludeSemantics(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 56,
                  height: height,
                  child: Padding(
                    padding: EdgeInsets.only(
                      top: (topPadding - 8).clamp(0.0, topPadding),
                      bottom: 2,
                      right: 6,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        _YAxisTick(
                          label: hasData
                              ? CurrencyFormatter.formatCompact(maxRevenue)
                              : 'Rp 0',
                        ),
                        _YAxisTick(
                          label: hasData
                              ? CurrencyFormatter.formatCompact(maxRevenue / 2)
                              : '-',
                        ),
                        const _YAxisTick(label: 'Rp 0'),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final plotWidth = math.max(
                        constraints.maxWidth,
                        buckets.length * minSlotWidth,
                      );

                      return SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: SizedBox(
                          width: plotWidth,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(
                                height: height,
                                width: plotWidth,
                                child: CustomPaint(
                                  painter: _RevenueLineChartPainter(
                                    buckets: buckets,
                                    maxRevenue: maxRevenue,
                                    lineColor: resolvedLineColor,
                                    gridColor: c.hairline,
                                    baselineColor: c.borderSubtle,
                                    dotBorderColor: c.cardBg,
                                    mutedDotColor: c.borderSubtle,
                                    textScale: textScale,
                                    topPadding: topPadding,
                                    bottomPadding: bottomPadding,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: buckets.map((bucket) {
                                  return Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 2,
                                      ),
                                      child: Text(
                                        bucket.label,
                                        textAlign: TextAlign.center,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTheme.tabular(
                                          TextStyle(
                                            fontSize: 10.5,
                                            height: 1.15,
                                            fontWeight: FontWeight.w500,
                                            color: c.mutedInk,
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _YAxisTick extends StatelessWidget {
  final String label;

  const _YAxisTick({required this.label});

  @override
  Widget build(BuildContext context) {
    final c = context.palette;
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerRight,
      child: Text(
        label,
        maxLines: 1,
        style: AppTheme.tabular(
          TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: c.mutedInk,
          ),
        ),
      ),
    );
  }
}

class _RevenueLineChartPainter extends CustomPainter {
  final List<SalesChartBucket> buckets;
  final double maxRevenue;
  final Color lineColor;
  final Color gridColor;
  final Color baselineColor;
  final Color dotBorderColor;
  final Color mutedDotColor;
  final double textScale;
  final double topPadding;
  final double bottomPadding;

  const _RevenueLineChartPainter({
    required this.buckets,
    required this.maxRevenue,
    required this.lineColor,
    required this.gridColor,
    required this.baselineColor,
    required this.dotBorderColor,
    required this.mutedDotColor,
    required this.textScale,
    required this.topPadding,
    required this.bottomPadding,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final drawHeight =
        (size.height - topPadding - bottomPadding).clamp(24.0, size.height);
    final baselineY = topPadding + drawHeight;
    final midY = topPadding + drawHeight / 2;

    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    final baselinePaint = Paint()
      ..color = baselineColor
      ..strokeWidth = 1;

    canvas.drawLine(Offset(0, topPadding), Offset(size.width, topPadding), gridPaint);
    canvas.drawLine(Offset(0, midY), Offset(size.width, midY), gridPaint);
    canvas.drawLine(Offset(0, baselineY), Offset(size.width, baselineY), baselinePaint);

    final slotWidth = size.width / buckets.length;
    final effectiveMax = maxRevenue > 0 ? maxRevenue : 1.0;

    final points = <Offset>[];
    for (var i = 0; i < buckets.length; i++) {
      final x = (i + 0.5) * slotWidth;
      final ratio = (buckets[i].revenue / effectiveMax).clamp(0.0, 1.0);
      final y = baselineY - (ratio * drawHeight);
      points.add(Offset(x, y));
    }

    if (points.isEmpty) return;

    final linePath = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      linePath.lineTo(points[i].dx, points[i].dy);
    }

    if (points.length > 1) {
      final areaPath = Path.from(linePath)
        ..lineTo(points.last.dx, baselineY)
        ..lineTo(points.first.dx, baselineY)
        ..close();

      final areaPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            lineColor.withValues(alpha: 0.22),
            lineColor.withValues(alpha: 0.02),
          ],
        ).createShader(Rect.fromLTWH(0, topPadding, size.width, drawHeight));
      canvas.drawPath(areaPath, areaPaint);

      final strokePaint = Paint()
        ..color = lineColor
        ..strokeWidth = 2.6
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      canvas.drawPath(linePath, strokePaint);
    }

    final dotBorderPaint = Paint()
      ..color = dotBorderColor
      ..style = PaintingStyle.fill;
    final dotFillPaint = Paint()
      ..color = lineColor
      ..style = PaintingStyle.fill;
    final dotMutedPaint = Paint()
      ..color = mutedDotColor
      ..style = PaintingStyle.fill;

    double lastLabelRight = -double.infinity;
    final labelScaler = TextScaler.linear(textScale.clamp(1.0, 1.35));

    for (var i = 0; i < points.length; i++) {
      final point = points[i];
      final revenue = buckets[i].revenue;
      final hasRevenue = revenue > 0;

      canvas.drawCircle(point, hasRevenue ? 5.2 : 3.8, dotBorderPaint);
      canvas.drawCircle(
        point,
        hasRevenue ? 3.8 : 2.5,
        hasRevenue ? dotFillPaint : dotMutedPaint,
      );

      if (hasRevenue) {
        final labelText = CurrencyFormatter.formatCompact(revenue);
        final textPainter = TextPainter(
          text: TextSpan(
            text: labelText,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: lineColor,
            ),
          ),
          textDirection: TextDirection.ltr,
          textScaler: labelScaler,
          maxLines: 1,
        )..layout();

        final idealX = point.dx - textPainter.width / 2;
        final clampedX = idealX
            .clamp(0.0, math.max(0.0, size.width - textPainter.width))
            .toDouble();
        final labelY = math.max(0.0, point.dy - textPainter.height - 6);

        if (clampedX >= lastLabelRight + 6) {
          textPainter.paint(canvas, Offset(clampedX, labelY));
          lastLabelRight = clampedX + textPainter.width;
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _RevenueLineChartPainter oldDelegate) {
    return oldDelegate.buckets != buckets ||
        oldDelegate.maxRevenue != maxRevenue ||
        oldDelegate.lineColor != lineColor ||
        oldDelegate.gridColor != gridColor ||
        oldDelegate.baselineColor != baselineColor ||
        oldDelegate.dotBorderColor != dotBorderColor ||
        oldDelegate.textScale != textScale;
  }
}
