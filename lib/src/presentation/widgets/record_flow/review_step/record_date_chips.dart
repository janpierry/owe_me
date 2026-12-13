import 'package:flutter/material.dart';
import 'package:owe_me/src/core/presentation/design_system/accent_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/neutral_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_sizes.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_spacing.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_text_styles.dart';
import 'package:owe_me/src/core/presentation/utils/owe_me_date_utils.dart';
import 'package:owe_me/src/presentation/models/enums/record_date_option.dart';

/// The review's "Quando": the chips Hoje, Ontem and Outra data
/// (`AnotarResumo`).
///
/// The chip that is on has a blue border and a ✓. "Outra data" carries a
/// calendar and opens the date picker; once a past day is picked, that chip
/// shows the day instead ("Qui, 10 de dez.", `EditarOcorrencia`).
class RecordDateChips extends StatelessWidget {
  final RecordDateOption selected;

  /// The record's date, written on "Outra data" when that chip is on.
  final DateTime date;

  /// The day "Hoje" stands for.
  final DateTime today;

  /// "Hoje" or "Ontem".
  final ValueChanged<RecordDateOption> onSelected;

  /// "Outra data".
  final VoidCallback onOtherDatePressed;

  const RecordDateChips({
    super.key,
    required this.selected,
    required this.date,
    required this.today,
    required this.onSelected,
    required this.onOtherDatePressed,
  });

  @override
  Widget build(BuildContext context) {
    final neutral = context.neutralColors;
    final isOtherDate = selected == RecordDateOption.other;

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
              'Quando',
              style: OweMeTextStyles.secundario.copyWith(color: neutral.tinta2),
            ),
          ),
          const SizedBox(height: OweMeSpacing.s8),
          Wrap(
            spacing: OweMeSpacing.s8,
            runSpacing: OweMeSpacing.s8,
            children: [
              for (final option in const [
                RecordDateOption.today,
                RecordDateOption.yesterday,
              ])
                _DateChip(
                  label: option.label,
                  isSelected: selected == option,
                  onTap: () => onSelected(option),
                ),
              _DateChip(
                label: isOtherDate
                    ? OweMeDateUtils.shortDate(date, today: today)
                    : RecordDateOption.other.label,
                isSelected: isOtherDate,
                icon: Icons.calendar_today_outlined,
                onTap: onOtherDatePressed,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A 44 px pill: a ✓ when on, otherwise [icon] if it has one.
class _DateChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final IconData? icon;
  final VoidCallback onTap;

  const _DateChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final neutral = context.neutralColors;
    final accent = context.accentColors;
    final icon = this.icon;

    final Widget? leading;
    if (isSelected) {
      leading = Icon(Icons.check, size: 18, color: accent.acentoTexto);
    } else if (icon != null) {
      leading = Padding(
        padding: const EdgeInsetsDirectional.only(start: OweMeSpacing.s4),
        child: Icon(icon, size: 18, color: neutral.tinta2),
      );
    } else {
      leading = null;
    }

    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: isSelected,
        child: Material(
          color: isSelected ? accent.acentoFundo : neutral.superficie,
          shape: StadiumBorder(
            side: isSelected
                ? BorderSide(color: accent.acentoTexto, width: 1.5)
                : BorderSide(color: neutral.contornoSuave),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: SizedBox(
              height: OweMeSizes.chip,
              child: Padding(
                padding: EdgeInsetsDirectional.only(
                  start: leading == null ? 14 : OweMeSpacing.s8,
                  end: 14,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (leading != null) ...[leading, const SizedBox(width: 6)],
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: OweMeTextStyles.rotulo.copyWith(
                          color: neutral.tinta,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
