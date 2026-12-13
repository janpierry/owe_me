import 'package:flutter/material.dart';

/// The header of the record flow's steps: a close button, the title and,
/// under it, the step indicator (`AnotarValor`).
///
/// It is 64 px tall. The close button leaves the step, the way the system's
/// back does.
class RecordFlowAppBar extends StatelessWidget implements PreferredSizeWidget {
  static const double height = 64;

  final String title;

  /// Usually a `RecordStepper`; none when editing a saved record.
  final Widget? stepper;

  const RecordFlowAppBar({super.key, required this.title, this.stepper});

  @override
  Size get preferredSize => const Size.fromHeight(height);

  @override
  Widget build(BuildContext context) {
    final stepper = this.stepper;
    return AppBar(
      toolbarHeight: height,
      automaticallyImplyLeading: false,
      leading: IconButton(
        icon: const Icon(Icons.close),
        tooltip: 'Fechar',
        onPressed: () => Navigator.of(context).maybePop(),
      ),
      // The leading slot is 56 px wide, so the title starts at 56 as drawn.
      titleSpacing: 0,
      centerTitle: false,
      title: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title),
          if (stepper != null) ...[const SizedBox(height: 4), stepper],
        ],
      ),
    );
  }
}
