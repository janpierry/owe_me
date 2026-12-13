import 'package:flutter/material.dart';
import 'package:owe_me/src/core/presentation/design_system/neutral_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_sizes.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_spacing.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_text_styles.dart';

/// A full-screen message in place of the Home's content: an icon in a
/// circle, a title, a line of explanation and its actions, as in `HomeVazia`
/// and `HomeErro`.
class HomeMessage extends StatelessWidget {
  /// The main action: a 52 px pill as wide as its label, as drawn.
  static final ButtonStyle primaryButtonStyle = FilledButton.styleFrom(
    minimumSize: const Size(0, OweMeSizes.bottomActionButton),
    padding: const EdgeInsets.symmetric(horizontal: OweMeSpacing.s24),
    iconSize: 20,
  );

  /// A secondary action under the main one: text only, 48 px tall.
  static final ButtonStyle secondaryButtonStyle = TextButton.styleFrom(
    padding: const EdgeInsets.symmetric(horizontal: OweMeSpacing.s12),
    textStyle: OweMeTextStyles.botaoTexto,
  );

  // The artboards draw these a step above the screen's own title and body
  // tokens: a 22 px title and 15 px text.
  static final TextStyle _titleStyle = OweMeTextStyles.tituloTela.copyWith(
    fontSize: 22,
    fontVariations: const [FontVariation('opsz', 22)],
  );
  static final TextStyle _bodyStyle = OweMeTextStyles.corpo.copyWith(
    fontSize: 15,
    fontWeight: FontWeight.w400,
    fontVariations: const [FontVariation('opsz', 15)],
  );

  final IconData icon;
  final Color iconColor;
  final Color iconBackgroundColor;
  final String title;
  final String body;

  /// The buttons, top to bottom, 4 px apart.
  final List<Widget> actions;

  const HomeMessage({
    super.key,
    required this.icon,
    required this.iconColor,
    required this.iconBackgroundColor,
    required this.title,
    required this.body,
    required this.actions,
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
                style: _titleStyle.copyWith(color: neutral.tinta),
              ),
            ),
            const SizedBox(height: OweMeSpacing.s8),
            Text(
              body,
              textAlign: TextAlign.center,
              style: _bodyStyle.copyWith(color: neutral.tinta2),
            ),
            const SizedBox(height: OweMeSpacing.s20),
            Column(
              mainAxisSize: MainAxisSize.min,
              spacing: OweMeSpacing.s4,
              children: actions,
            ),
          ],
        ),
      ),
    );
  }
}
