import 'package:flutter/material.dart';
import 'package:owe_me/src/core/presentation/design_system/neutral_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_radii.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_spacing.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_text_styles.dart';

/// The history of a person with no records yet (`PessoaQuites`): a dashed
/// card that points to "Anotar".
class HistoryEmpty extends StatelessWidget {
  final String nickname;

  const HistoryEmpty({super.key, required this.nickname});

  @override
  Widget build(BuildContext context) {
    final neutral = context.neutralColors;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: OweMeSpacing.screenMargin,
      ),
      child: CustomPaint(
        painter: _DashedBorderPainter(
          color: neutral.contornoSuave,
          radius: OweMeRadii.list,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: OweMeSpacing.s24,
            vertical: OweMeSpacing.s32,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ExcludeSemantics(
                child: Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: neutral.superficie2,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.menu_book_outlined,
                    size: 28,
                    color: neutral.tinta2,
                  ),
                ),
              ),
              const SizedBox(height: OweMeSpacing.s12),
              Text(
                'Nada anotado com $nickname',
                textAlign: TextAlign.center,
                style: OweMeTextStyles.corpo.copyWith(
                  fontWeight: FontWeight.w600,
                  color: neutral.tinta,
                ),
              ),
              const SizedBox(height: OweMeSpacing.s4),
              Text(
                'Quando comprar algo para $nickname, toque em Anotar.',
                textAlign: TextAlign.center,
                style: OweMeTextStyles.rotulo.copyWith(
                  fontWeight: FontWeight.w400,
                  color: neutral.tinta2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A 1 px dashed rounded border, which [BoxDecoration] can't draw.
class _DashedBorderPainter extends CustomPainter {
  final Color color;
  final double radius;

  const _DashedBorderPainter({required this.color, required this.radius});

  static const double _dash = 3;
  static const double _gap = 3;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    // Half a pixel in, so the 1 px line lands inside the card, as in CSS.
    final border = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    ).deflate(0.5);
    for (final metric in (Path()..addRRect(border)).computeMetrics()) {
      for (var start = 0.0; start < metric.length; start += _dash + _gap) {
        canvas.drawPath(metric.extractPath(start, start + _dash), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.radius != radius;
}
