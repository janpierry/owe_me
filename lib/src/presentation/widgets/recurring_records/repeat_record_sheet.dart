import 'package:flutter/material.dart';
import 'package:owe_me/src/core/presentation/design_system/accent_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/neutral_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_radii.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_spacing.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_text_styles.dart';
import 'package:owe_me/src/domain/validation/rules/recurrence_rules.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';
import 'package:owe_me/src/domain/value_objects/recurrence_rule.dart';
import 'package:owe_me/src/presentation/models/record_flow/record_repetition.dart';
import 'package:owe_me/src/presentation/widgets/recurring_records/month_count_stepper.dart';
import 'package:owe_me/src/presentation/widgets/recurring_records/recurrence_labels.dart';
import 'package:owe_me/src/presentation/widgets/shared/owe_me_sheet.dart';

/// The "Repetir todo dia 12" sheet of the review (`AnotarRepeticao`,
/// `docs/design/proposta.md` §3.7 C and §7.1): not repeating, every month
/// with no end, or for a number of months, with − / + and the last date and
/// total.
///
/// The day comes from the record's date. "Pronto" closes it with the choice;
/// ✕ or a tap outside leaves the review as it was.
class RepeatRecordSheet extends StatefulWidget {
  /// The choice the review has now.
  final RecordRepetition initial;

  /// The record's date: the first of the recurrence, whose day it repeats on.
  final DateTime startDate;

  /// The record's amount, for the total.
  final Money amount;

  /// Where the months stepper starts when no number was chosen yet (§3.7 C).
  static const int defaultMonths = 12;

  const RepeatRecordSheet({
    super.key,
    required this.initial,
    required this.startDate,
    required this.amount,
  });

  /// Opens the sheet; completes with the choice made, or with null when it
  /// was closed without "Pronto".
  static Future<RecordRepetition?> show(
    BuildContext context, {
    required RecordRepetition initial,
    required DateTime startDate,
    required Money amount,
  }) {
    return showModalBottomSheet<RecordRepetition>(
      context: context,
      isScrollControlled: true,
      builder: (_) => RepeatRecordSheet(
        initial: initial,
        startDate: startDate,
        amount: amount,
      ),
    );
  }

  @override
  State<RepeatRecordSheet> createState() => _RepeatRecordSheetState();
}

enum _Option { none, noEnd, months }

class _RepeatRecordSheetState extends State<RepeatRecordSheet> {
  late _Option _option;
  late int _months;

  @override
  void initState() {
    super.initState();
    switch (widget.initial) {
      case NoRepetition():
        _option = _Option.none;
        _months = RepeatRecordSheet.defaultMonths;
      case MonthlyRepetition(months: null):
        _option = _Option.noEnd;
        _months = RepeatRecordSheet.defaultMonths;
      case MonthlyRepetition(:final int months):
        _option = _Option.months;
        _months = months;
    }
  }

  RecordRepetition get _choice => switch (_option) {
    _Option.none => const NoRepetition(),
    _Option.noEnd => const MonthlyRepetition(),
    _Option.months => MonthlyRepetition(months: _months),
  };

  /// "Última: 12 de setembro de 2027 · total R$ 2.899,00".
  String _lastOccurrence() {
    final rule = RecurrenceRule.create(
      startDate: widget.startDate,
      dayOfMonth: widget.startDate.day,
      occurrences: _months,
    );
    return rule.fold((failure) => '', (rule) {
      final lastPeriod = rule.lastPeriod ?? rule.startPeriod;
      return RecurrenceLabels.lastOccurrence(
        lastDate: rule.dateFor(lastPeriod),
        total: Money(cents: widget.amount.cents * _months),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final neutral = context.neutralColors;
    final day = widget.startDate.day;

    return OweMeSheet(
      title: 'Repetir todo dia $day',
      subtitle: RecurrenceLabels.sheetExplanation(day),
      children: [
        _OptionGroup(
          children: [
            _OptionRow(
              title: 'Não repetir',
              isSelected: _option == _Option.none,
              onTap: () => setState(() => _option = _Option.none),
            ),
            _OptionRow(
              title: 'Todo mês, sem data para acabar',
              example: 'Ex.: streaming, mensalidade',
              isSelected: _option == _Option.noEnd,
              onTap: () => setState(() => _option = _Option.noEnd),
            ),
            _OptionRow(
              title: 'Todo mês, por um número de meses',
              example: 'Ex.: compra parcelada no seu cartão',
              isSelected: _option == _Option.months,
              onTap: () => setState(() => _option = _Option.months),
            ),
          ],
        ),
        if (_option == _Option.months)
          Column(
            spacing: 6,
            children: [
              MonthCountStepper(
                count: _months,
                min: RecurrenceRules.minOccurrences,
                onChanged: (months) => setState(() => _months = months),
              ),
              Text(
                _lastOccurrence(),
                textAlign: TextAlign.center,
                style: OweMeTextStyles.secundario.copyWith(
                  color: neutral.tinta2,
                ),
              ),
            ],
          ),
        FilledButton(
          style: OweMeSheet.primaryButtonStyle,
          onPressed: () => Navigator.of(context).pop(_choice),
          child: const Text('Pronto'),
        ),
      ],
    );
  }
}

/// The options in one card, split by lines that start past the radio.
class _OptionGroup extends StatelessWidget {
  final List<Widget> children;

  const _OptionGroup({required this.children});

  @override
  Widget build(BuildContext context) {
    final neutral = context.neutralColors;
    return Material(
      color: neutral.superficie,
      shape: RoundedRectangleBorder(
        borderRadius: OweMeRadii.listBorder,
        side: BorderSide(color: neutral.fio),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, child) in children.indexed) ...[
            if (index > 0) const Divider(indent: _OptionRow.dividerIndent),
            child,
          ],
        ],
      ),
    );
  }
}

/// One option: a 22 px radio, the title and, below, an example. The chosen
/// one is tinted blue and its title is bolder.
class _OptionRow extends StatelessWidget {
  final String title;
  final String? example;
  final bool isSelected;
  final VoidCallback onTap;

  static const double _radio = 22;
  static const double _gap = 14;

  /// Past the radio, in line with the title.
  static const double dividerIndent = OweMeSpacing.s16 + _radio + _gap;

  const _OptionRow({
    required this.title,
    required this.isSelected,
    required this.onTap,
    this.example,
  });

  @override
  Widget build(BuildContext context) {
    final neutral = context.neutralColors;
    final accent = context.accentColors;
    final example = this.example;

    return MergeSemantics(
      child: Semantics(
        inMutuallyExclusiveGroup: true,
        checked: isSelected,
        button: true,
        child: Material(
          color: isSelected ? accent.acentoFundo : Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 60),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: OweMeSpacing.s16,
                  vertical: 10,
                ),
                child: Row(
                  spacing: _gap,
                  children: [
                    ExcludeSemantics(
                      child: Container(
                        width: _radio,
                        height: _radio,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isSelected
                                ? accent.acentoTexto
                                : neutral.contorno,
                            width: 2,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: isSelected
                            ? Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: accent.acentoTexto,
                                ),
                              )
                            : null,
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: OweMeTextStyles.corpo.copyWith(
                              fontWeight: isSelected
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                              color: neutral.tinta,
                            ),
                          ),
                          if (example != null)
                            Text(
                              example,
                              style: OweMeTextStyles.secundario.copyWith(
                                color: neutral.tinta2,
                              ),
                            ),
                        ],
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
