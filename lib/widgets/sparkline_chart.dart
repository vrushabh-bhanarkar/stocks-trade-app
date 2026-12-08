import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';

/// Lightweight live mini price chart rendered via [CustomPainter].
class SparklineChart extends StatelessWidget {
  const SparklineChart({
    super.key,
    required this.points,
    required this.isGain,
    this.baseline,
    this.strokeWidth = 1.8,
    this.showEndDot = true,
    this.showBaseline = false,
  });

  final List<double> points;
  final bool isGain;
  final double? baseline;
  final double strokeWidth;
  final bool showEndDot;
  final bool showBaseline;

  @override
  Widget build(BuildContext context) {
    final color = isGain ? AppTheme.gain : AppTheme.loss;
    return RepaintBoundary(
      child: CustomPaint(
        painter: _SparklinePainter(
          points: points,
          color: color,
          baseline: baseline,
          strokeWidth: strokeWidth,
          showEndDot: showEndDot,
          showBaseline: showBaseline,
        ),
      ),
    );
  }
}

class _SparklinePainter extends CustomPainter {
  const _SparklinePainter({
    required this.points,
    required this.color,
    required this.baseline,
    required this.strokeWidth,
    required this.showEndDot,
    required this.showBaseline,
  });

  final List<double> points;
  final Color color;
  final double? baseline;
  final double strokeWidth;
  final bool showEndDot;
  final bool showBaseline;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2 || size.width <= 0 || size.height <= 0) {
      return;
    }

    var minVal = points.reduce(math.min);
    var maxVal = points.reduce(math.max);
    if (showBaseline && baseline != null) {
      minVal = math.min(minVal, baseline!);
      maxVal = math.max(maxVal, baseline!);
    }

    final span = maxVal - minVal;
    final paddingY = size.height * 0.14;
    final usableHeight = size.height - paddingY * 2;
    final usableWidth = showEndDot ? size.width - 4 : size.width;

    double yFor(double val) {
      if (span <= 1e-9) {
        return size.height / 2;
      }
      final norm = (val - minVal) / span;
      return size.height - paddingY - (norm * usableHeight);
    }

    if (showBaseline && baseline != null) {
      final baseY = yFor(baseline!);
      final dashPaint = Paint()
        ..color = AppTheme.textMuted.withValues(alpha: 0.35)
        ..strokeWidth = 1;
      const dashWidth = 4.0;
      const gap = 4.0;
      var x = 0.0;
      while (x < usableWidth) {
        canvas.drawLine(
          Offset(x, baseY),
          Offset(math.min(x + dashWidth, usableWidth), baseY),
          dashPaint,
        );
        x += dashWidth + gap;
      }
    }

    final path = Path();
    final stepX = usableWidth / (points.length - 1);
    final offsets = <Offset>[
      for (var i = 0; i < points.length; i++)
        Offset(i * stepX, yFor(points[i])),
    ];

    path.moveTo(offsets.first.dx, offsets.first.dy);
    for (var i = 0; i < offsets.length - 1; i++) {
      final p0 = offsets[i];
      final p1 = offsets[i + 1];
      final midX = (p0.dx + p1.dx) / 2;
      path.cubicTo(midX, p0.dy, midX, p1.dy, p1.dx, p1.dy);
    }

    final fillPath = Path.from(path)
      ..lineTo(offsets.last.dx, size.height)
      ..lineTo(offsets.first.dx, size.height)
      ..close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: <Color>[
          color.withValues(alpha: 0.28),
          color.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawPath(fillPath, fillPaint);

    final linePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, linePaint);

    if (showEndDot) {
      final last = offsets.last;
      canvas.drawCircle(
        last,
        4.2,
        Paint()..color = color.withValues(alpha: 0.28),
      );
      canvas.drawCircle(
        last,
        2.2,
        Paint()..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter oldDelegate) {
    return oldDelegate.points != points ||
        oldDelegate.color != color ||
        oldDelegate.baseline != baseline ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}
