import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_spacing.dart';
import 'package:owe_me/src/core/presentation/formatters/money_formatter.dart';
import 'package:owe_me/src/presentation/blocs/record_flow/review_step/record_review_step_bloc.dart';
import 'package:owe_me/src/presentation/widgets/record_flow/review_step/record_balance_preview_panel.dart';
import 'package:owe_me/src/presentation/widgets/record_flow/review_step/record_date_chips.dart';
import 'package:owe_me/src/presentation/widgets/record_flow/review_step/record_payment_method_buttons.dart';
import 'package:owe_me/src/presentation/widgets/record_flow/review_step/record_review_description_row.dart';
import 'package:owe_me/src/presentation/widgets/record_flow/review_step/record_review_repeat_row.dart';
import 'package:owe_me/src/presentation/widgets/record_flow/review_step/record_review_value_row.dart';
import 'package:owe_me/src/presentation/widgets/record_flow/review_step/record_summary_card.dart';
import 'package:owe_me/src/presentation/widgets/recurring_records/recurrence_labels.dart';
import 'package:owe_me/src/presentation/widgets/recurring_records/source_recurrence_note.dart';

/// The record flow's review, top to bottom: the card with the person, type
/// and amount, the description and "Quando", then the balance before and
/// after (`AnotarResumo`, `EditarRegistro`). When editing, the balance after
/// counts the new version in place of the saved one. A payment has "Como"
/// (Pix | Dinheiro) in place of the description, and "Saldo inteiro" under
/// an amount that settles the balance (`AnotarResumoPagou`). A record a
/// recurrence created starts with a note about it (`EditarOcorrencia`).
///
/// It scrolls when the text is large. Leaving the step to change a field is
/// the page's job, through [onValueTap], [onDescriptionTap] and
/// [onOtherDatePressed].
class RecordReviewStepBody extends StatelessWidget {
  final RecordReviewStepState state;
  final VoidCallback onValueTap;
  final VoidCallback onDescriptionTap;
  final VoidCallback onOtherDatePressed;

  /// The "Repetir" row, shown for a new debt or credit.
  final VoidCallback onRepeatTap;

  /// "Editar a repetição", in the note of a record a recurrence created.
  final VoidCallback onEditSourceRecurrence;

  const RecordReviewStepBody({
    super.key,
    required this.state,
    required this.onValueTap,
    required this.onDescriptionTap,
    required this.onOtherDatePressed,
    required this.onRepeatTap,
    required this.onEditSourceRecurrence,
  });

  /// The line under the amount: "Antes: R\$ 45,00" when an edit changed it
  /// (`EditarRegistro`), "Saldo inteiro" when a payment settles the balance
  /// (`AnotarResumoPagou`), or both.
  static String? _amountNote(RecordReviewStepState state) {
    final before = state.amountBefore;
    final notes = [
      if (before != null) 'Antes: ${MoneyFormatter.toStringCurrency(before)}',
      if (state.paysWholeBalance) 'Saldo inteiro',
    ];
    return notes.isEmpty ? null : notes.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<RecordReviewStepBloc>();
    final debtor = state.debtor;
    final preview = state.balancePreview;
    final recurrence = state.recurrence;
    final sourceRecurrence = state.setup.sourceRecurrence;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        OweMeSpacing.screenMargin,
        OweMeSpacing.s12,
        OweMeSpacing.screenMargin,
        OweMeSpacing.s16,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (sourceRecurrence != null) ...[
            SourceRecurrenceNote(
              recurrence: sourceRecurrence,
              onEditRecurrence: onEditSourceRecurrence,
            ),
            const SizedBox(height: OweMeSpacing.s20),
          ],
          RecordSummaryCard(
            sections: [
              RecordReviewValueRow(
                nickname: debtor.nickname,
                kind: state.kind,
                amount: state.amount,
                note: _amountNote(state),
                onTap: onValueTap,
              ),
              if (state.isPayment)
                RecordPaymentMethodButtons(
                  selected: state.paymentMethod,
                  onSelected: (method) => bloc.add(
                    RecordReviewStepPaymentMethodSelected(method: method),
                  ),
                )
              else
                RecordReviewDescriptionRow(
                  description: state.description,
                  isFavorite: state.isFavorite,
                  onTap: onDescriptionTap,
                  onStarPressed: state.showsStar
                      ? () => bloc.add(const RecordReviewStepStarPressed())
                      : null,
                ),
              RecordDateChips(
                selected: state.dateOption,
                date: state.date,
                today: state.today,
                onSelected: (option) => bloc.add(
                  RecordReviewStepDateOptionSelected(option: option),
                ),
                onOtherDatePressed: onOtherDatePressed,
              ),
              if (state.canRepeat)
                RecordReviewRepeatRow(
                  value: RecurrenceLabels.repetition(
                    state.repetition,
                    dayOfMonth: state.date.day,
                  ),
                  isOn: state.repeats,
                  onTap: onRepeatTap,
                ),
            ],
          ),
          if (preview != null) ...[
            const SizedBox(height: OweMeSpacing.s20),
            RecordBalancePreviewPanel(
              nickname: debtor.nickname,
              preview: preview,
              note: recurrence == null
                  ? null
                  : RecurrenceLabels.repetitionNote(
                      recurrence,
                      createdNow: state.recordsCreatedNow,
                    ),
            ),
          ],
        ],
      ),
    );
  }
}
