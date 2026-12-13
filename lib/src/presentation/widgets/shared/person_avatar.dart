import 'package:flutter/material.dart';
import 'package:owe_me/src/core/presentation/design_system/neutral_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_text_styles.dart';

enum PersonAvatarSize {
  /// People list and summary rows.
  regular(diameter: 40, fontSize: 14),

  /// Next to a name in a step's header.
  small(diameter: 28, fontSize: 11);

  final double diameter;
  final double fontSize;

  const PersonAvatarSize({required this.diameter, required this.fontSize});
}

/// A circle with a person's initials, on `superficie2`.
///
/// It is decorative: the name is always written next to it, so screen readers
/// skip it.
class PersonAvatar extends StatelessWidget {
  final String nickname;
  final PersonAvatarSize size;

  const PersonAvatar({
    super.key,
    required this.nickname,
    this.size = PersonAvatarSize.regular,
  });

  /// The first letter of each of the first two words, in upper case:
  /// "Ana Paula" → "AP", "Bia" → "B".
  static String initialsOf(String nickname) {
    return nickname
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .take(2)
        .map((word) => word.characters.first.toUpperCase())
        .join();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.neutralColors;
    return ExcludeSemantics(
      child: Container(
        width: size.diameter,
        height: size.diameter,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: colors.superficie2,
          shape: BoxShape.circle,
        ),
        child: Text(
          initialsOf(nickname),
          maxLines: 1,
          softWrap: false,
          style: OweMeTextStyles.rotulo.copyWith(
            fontSize: size.fontSize,
            height: 1,
            fontWeight: FontWeight.w600,
            color: colors.tinta,
          ),
        ),
      ),
    );
  }
}
