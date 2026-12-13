import 'package:flutter/material.dart';
import 'package:owe_me/src/core/presentation/design_system/accent_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_radii.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_sizes.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_spacing.dart';

/// The floating "Anotar" button: the app's main action, bottom right, in the
/// thumb zone (`docs/design/proposta.md` §3.6 and §4.4).
///
/// Put it in [Scaffold.floatingActionButton], with [location] as the
/// scaffold's `floatingActionButtonLocation`.
class NewRecordFab extends StatelessWidget {
  final VoidCallback onPressed;

  const NewRecordFab({super.key, required this.onPressed});

  /// Bottom right, with the screen's 20 px side margin where Material's
  /// default leaves 16. The bottom gap stays Material's 16 px above the safe
  /// area, as drawn.
  static const FloatingActionButtonLocation location =
      _EndFloatAtScreenMargin();

  /// Room to leave under the last item of a scrolling list, so the button
  /// never covers it when the list is scrolled to the end: the button, its
  /// 16 px margin and 16 px of air between them. Add the bottom safe area.
  static const double clearance = OweMeSizes.fab + 2 * OweMeSpacing.s16;

  @override
  Widget build(BuildContext context) {
    // The design's shadow is tinted blue in light mode (`sombraAnotar`), but a
    // Material elevation only casts a neutral one. So the button lies flat on
    // a box that casts the design's shadow.
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: OweMeRadii.fabBorder,
        boxShadow: [context.accentColors.sombraAnotar],
      ),
      child: FloatingActionButton.extended(
        onPressed: onPressed,
        elevation: 0,
        focusElevation: 0,
        hoverElevation: 0,
        highlightElevation: 0,
        extendedPadding: const EdgeInsetsDirectional.only(start: 18, end: 24),
        extendedIconLabelSpacing: 10,
        icon: const Icon(Icons.edit_outlined, size: 22),
        label: const Text('Anotar'),
      ),
    );
  }
}

/// Material's `endFloat`, [OweMeSpacing.screenMargin] from the side.
final class _EndFloatAtScreenMargin extends StandardFabLocation
    with FabFloatOffsetY {
  const _EndFloatAtScreenMargin();

  @override
  double getOffsetX(
    ScaffoldPrelayoutGeometry scaffoldGeometry,
    double adjustment,
  ) {
    const margin = OweMeSpacing.screenMargin;
    return switch (scaffoldGeometry.textDirection) {
      TextDirection.ltr =>
        scaffoldGeometry.scaffoldSize.width -
            margin -
            scaffoldGeometry.minInsets.right -
            scaffoldGeometry.floatingActionButtonSize.width +
            adjustment,
      TextDirection.rtl =>
        margin + scaffoldGeometry.minInsets.left - adjustment,
    };
  }

  @override
  String toString() => 'NewRecordFab.location';
}
