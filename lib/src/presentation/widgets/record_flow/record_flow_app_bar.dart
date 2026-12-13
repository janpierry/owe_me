import 'package:flutter/material.dart';
import 'package:owe_me/src/core/presentation/design_system/neutral_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_text_styles.dart';

/// The button before the title of a record flow step. Either one leaves the
/// step, the way the system's back does.
enum RecordFlowLeading {
  /// ✕ "Fechar": the first step, which leaves the flow (`AnotarValor`).
  close(Icons.close, 'Fechar'),

  /// ← "Voltar": the later steps, which go back a step (`AnotarDescricao`).
  back(Icons.arrow_back, 'Voltar');

  final IconData icon;
  final String tooltip;

  const RecordFlowLeading(this.icon, this.tooltip);
}

/// The header of the record flow's steps: a close or back button, the title
/// and, under it, the step indicator (`AnotarValor`, `AnotarDescricao`) or a
/// short line ([subtitle], as "Ana Paula" in `PessoaRepeticoes`).
///
/// It is 64 px tall.
class RecordFlowAppBar extends StatelessWidget implements PreferredSizeWidget {
  static const double height = 64;

  final String title;

  /// Usually a `RecordStepper`; none when editing a saved record.
  final Widget? stepper;

  /// A line under the title, when there is no [stepper].
  final String? subtitle;

  final RecordFlowLeading leading;

  const RecordFlowAppBar({
    super.key,
    required this.title,
    this.stepper,
    this.subtitle,
    this.leading = RecordFlowLeading.close,
  });

  @override
  Size get preferredSize => const Size.fromHeight(height);

  @override
  Widget build(BuildContext context) {
    final stepper = this.stepper;
    final subtitle = this.subtitle;
    return AppBar(
      toolbarHeight: height,
      automaticallyImplyLeading: false,
      leading: IconButton(
        icon: Icon(leading.icon),
        tooltip: leading.tooltip,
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
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: OweMeTextStyles.secundario.copyWith(
                color: context.neutralColors.tinta2,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
