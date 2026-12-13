import 'package:flutter/material.dart';
import 'package:owe_me/src/core/presentation/design_system/accent_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/neutral_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_sizes.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_spacing.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_text_styles.dart';
import 'package:owe_me/src/core/presentation/extensions/payment_method_ui_extensions.dart';
import 'package:owe_me/src/domain/enums/payment_method.dart';

/// A payment's "Como" on the review: Pix | Dinheiro, side by side in one
/// pill (`AnotarResumoPagou`, `docs/design/proposta.md` §7.1, "Passo 3").
///
/// The segment that is on has a light blue background and a ✓. Pix comes
/// first: it is how friends usually pay back.
class RecordPaymentMethodButtons extends StatelessWidget {
  static const List<PaymentMethod> methods = [
    PaymentMethod.pix,
    PaymentMethod.cash,
  ];

  /// The segment that is on; none while a new payment's method loads.
  final PaymentMethod? selected;

  final ValueChanged<PaymentMethod> onSelected;

  const RecordPaymentMethodButtons({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final neutral = context.neutralColors;
    final accent = context.accentColors;
    final selected = this.selected;

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        OweMeSpacing.screenMargin,
        OweMeSpacing.s12,
        OweMeSpacing.screenMargin,
        14,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              'Como',
              style: OweMeTextStyles.secundario.copyWith(color: neutral.tinta2),
            ),
          ),
          const SizedBox(height: OweMeSpacing.s8),
          SegmentedButton<PaymentMethod>(
            segments: [
              for (final method in methods)
                ButtonSegment(value: method, label: Text(method.label)),
            ],
            selected: {?selected},
            // Nothing is on while the last method loads. Tapping the segment
            // that is on keeps it on: the page ignores the empty set.
            emptySelectionAllowed: true,
            selectedIcon: const Icon(Icons.check, size: 18),
            expandedInsets: EdgeInsets.zero,
            onSelectionChanged: (selection) {
              if (selection.isNotEmpty) onSelected(selection.single);
            },
            style: ButtonStyle(
              minimumSize: const WidgetStatePropertyAll(
                Size.fromHeight(OweMeSizes.chip),
              ),
              textStyle: WidgetStatePropertyAll(
                OweMeTextStyles.rotulo.copyWith(fontWeight: FontWeight.w600),
              ),
              foregroundColor: WidgetStatePropertyAll(neutral.tinta),
              iconColor: WidgetStatePropertyAll(accent.acentoTexto),
              backgroundColor: WidgetStateProperty.resolveWith(
                (states) => states.contains(WidgetState.selected)
                    ? accent.acentoFundo
                    : neutral.superficie,
              ),
              side: WidgetStatePropertyAll(BorderSide(color: neutral.contorno)),
            ),
          ),
        ],
      ),
    );
  }
}
