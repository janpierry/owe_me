import 'package:flutter/material.dart';
import 'package:owe_me/src/core/presentation/design_system/accent_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/neutral_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_spacing.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_text_styles.dart';

/// The review's last row, "Repetir", for a new debt or credit: ↻, "Repetir"
/// over "Não repete" or the rule ("Todo dia 12 · por 10 meses"), and a
/// chevron (`AnotarResumo`, `AnotarResumoRepete`). Tapping it opens the
/// "Repetir" sheet.
///
/// The icon turns blue and the value dark once the record repeats.
class RecordReviewRepeatRow extends StatelessWidget {
  /// "Não repete", or the rule.
  final String value;

  /// Whether the record repeats.
  final bool isOn;

  final VoidCallback onTap;

  const RecordReviewRepeatRow({
    super.key,
    required this.value,
    required this.isOn,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final neutral = context.neutralColors;
    final accent = context.accentColors;

    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 64),
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                OweMeSpacing.screenMargin,
                10,
                OweMeSpacing.s16,
                10,
              ),
              child: Row(
                spacing: OweMeSpacing.s12,
                children: [
                  Icon(
                    Icons.repeat,
                    size: 20,
                    color: isOn ? accent.acentoTexto : neutral.tinta2,
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Repetir',
                          style: OweMeTextStyles.secundario.copyWith(
                            color: neutral.tinta2,
                          ),
                        ),
                        Text(
                          value,
                          style: OweMeTextStyles.corpo.copyWith(
                            fontWeight: FontWeight.w400,
                            color: isOn ? neutral.tinta : neutral.tinta2,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right, size: 20, color: neutral.tinta2),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
