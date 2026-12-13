import 'package:flutter/widgets.dart';

/// A 1 px dashed outline around a rounded rectangle, for a [CustomPaint]'s
/// `foregroundPainter`: the "Nova pessoa" chip and the empty favorites box.
/// Flutter's borders are solid only.
class DashedOutlinePainter extends CustomPainter {
  static const double _dash = 4;
  static const double _gap = 3;

  final Color color;

  /// The corners' radius; null for a stadium (fully round ends).
  final double? radius;

  const DashedOutlinePainter({required this.color, this.radius});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(0.5);
    final outline = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          rect,
          Radius.circular(radius ?? rect.height / 2),
        ),
      );
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (final metric in outline.computeMetrics()) {
      for (var start = 0.0; start < metric.length; start += _dash + _gap) {
        canvas.drawPath(metric.extractPath(start, start + _dash), paint);
      }
    }
  }

  @override
  bool shouldRepaint(DashedOutlinePainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.radius != radius;
}
