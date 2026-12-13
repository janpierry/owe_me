import 'package:flutter/material.dart';
import 'package:owe_me/src/core/presentation/design_system/neutral_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_spacing.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_text_styles.dart';

/// A full-screen message in place of the Home's content: an icon in a
/// circle, a title, a line of explanation and one action, as in `HomeVazia`
/// and `HomeErro`.
class HomeMessage extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBackgroundColor;
  final String title;
  final String body;
  final Widget action;

  const HomeMessage({
    super.key,
    required this.icon,
    required this.iconColor,
    required this.iconBackgroundColor,
    required this.title,
    required this.body,
    required this.action,
  });

  @override
  Widget build(BuildContext context) {
    final neutral = context.neutralColors;

    return Center(
      child: SingleChildScrollView(
        // More room below than above, so the message sits a little high, as
        // drawn.
        padding: const EdgeInsets.fromLTRB(
          OweMeSpacing.s32,
          OweMeSpacing.s24,
          OweMeSpacing.s32,
          120,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ExcludeSemantics(
              child: Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  color: iconBackgroundColor,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 44, color: iconColor),
              ),
            ),
            const SizedBox(height: OweMeSpacing.s20),
            Semantics(
              header: true,
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: OweMeTextStyles.tituloTela.copyWith(
                  color: neutral.tinta,
                ),
              ),
            ),
            const SizedBox(height: OweMeSpacing.s8),
            Text(
              body,
              textAlign: TextAlign.center,
              style: OweMeTextStyles.corpo.copyWith(
                fontWeight: FontWeight.w400,
                color: neutral.tinta2,
              ),
            ),
            const SizedBox(height: OweMeSpacing.s20),
            action,
          ],
        ),
      ),
    );
  }
}
