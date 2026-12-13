import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:owe_me/src/core/presentation/design_system/neutral_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_spacing.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_text_styles.dart';
import 'package:owe_me/src/presentation/blocs/record_flow/review_step/record_review_step_bloc.dart';
import 'package:owe_me/src/presentation/models/drafts/record_draft.dart';
import 'package:owe_me/src/presentation/models/enums/form_status.dart';
import 'package:owe_me/src/presentation/models/enums/record_date_option.dart';
import 'package:owe_me/src/presentation/models/enums/record_step.dart';
import 'package:owe_me/src/presentation/models/record_flow/favorite_change.dart';
import 'package:owe_me/src/presentation/models/record_flow/record_flow_result.dart';
import 'package:owe_me/src/presentation/navigation/record_flow.dart';
import 'package:owe_me/src/presentation/widgets/record_flow/record_flow_app_bar.dart';
import 'package:owe_me/src/presentation/widgets/record_flow/record_flow_footer.dart';
import 'package:owe_me/src/presentation/widgets/record_flow/record_stepper.dart';
import 'package:owe_me/src/presentation/widgets/record_flow/review_step/record_review_step_body.dart';
import 'package:owe_me/src/presentation/widgets/recurring_records/repeat_record_sheet.dart';
import 'package:owe_me/src/presentation/containers/recurring_records/edit_recurring_record_container.dart';
import 'package:owe_me/src/presentation/models/recurrence_edit_result.dart';
import 'package:owe_me/src/presentation/widgets/shared/undo_snack_bar.dart';

/// Where the step leads once the record is saved, or deleted when editing.
typedef RecordReviewStepDone = void Function(
  BuildContext context,
  RecordFlowResult result,
);

/// The record flow's third step, "Confira" (`docs/design/proposta.md` §3.4
/// and §5, "Passo 3"): the record at once, with its date and the balance
/// before and after, then "Anotar". A payment also says how it was paid, and
/// its indicator has two steps (`AnotarResumoPagou`).
///
/// The rows of the card go back to the first two steps, which return here
/// with what changed. Editing a saved record opens on this step: the header
/// reads "Editar anotação" over the person's nickname, "Antes: R\$ 45,00"
/// shows under a changed amount, and the footer has "Excluir" beside
/// "Salvar alterações" (`EditarRegistro`). Excluir deletes at once, with no
/// dialog: the screen it returns to offers "Desfazer".
class RecordReviewStepPage extends StatelessWidget {
  /// The earliest day the date picker offers.
  static final DateTime firstDate = DateTime(2000);

  final RecordReviewStepDone onDone;

  const RecordReviewStepPage({super.key, required this.onDone});

  void _listen(BuildContext context, RecordReviewStepState state) {
    final messenger = ScaffoldMessenger.of(context);
    final result = state.result;
    if (result != null) {
      // A favorite's snackbar belongs to this step, not to where it leads.
      messenger.hideCurrentSnackBar();
      onDone(context, result);
      return;
    }
    if (state.saveStatus == FormStatus.error) {
      _showSnackBar(
        context,
        state.isEditingRecord
            ? 'Não foi possível salvar as alterações.'
            : 'Não foi possível anotar.',
      );
    }
    if (state.deleteStatus == FormStatus.error) {
      _showSnackBar(context, 'Não foi possível excluir a anotação.');
    }

    final change = state.favoriteChange;
    if (change != null) {
      _showSnackBar(
        context,
        switch (change) {
          FavoriteSaved(:final favorite) =>
            '“${favorite.description}” salva nas favoritas',
          FavoriteRemoved(:final favorite) =>
            '“${favorite.description}” saiu das favoritas',
        },
        onUndo: () => context.read<RecordReviewStepBloc>().add(
          RecordReviewStepUndoRequested(change: change),
        ),
      );
    }

    final error = state.favoriteChangeError;
    if (error != null) {
      _showSnackBar(context, switch (error) {
        FavoriteChangeError.save => 'Não foi possível salvar a favorita.',
        FavoriteChangeError.remove => 'Não foi possível tirar a favorita.',
      });
    }
  }

  void _showSnackBar(
    BuildContext context,
    String message, {
    VoidCallback? onUndo,
  }) {
    // The footer is part of the body, so the snackbar keeps clear of it on
    // its own, as in the description step.
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          margin: const EdgeInsets.fromLTRB(
            16,
            0,
            16,
            RecordFlowFooter.height + 8,
          ),
          // SnackBar's default without "Desfazer"; longer with it.
          duration: onUndo == null
              ? const Duration(milliseconds: 4000)
              : UndoSnackBar.duration,
          // A snackbar with an action would otherwise stay until tapped.
          persist: false,
          action: onUndo == null
              ? null
              : SnackBarAction(label: 'Desfazer', onPressed: onUndo),
        ),
      );
  }

  /// The first step, to change the person, the type or the amount.
  Future<void> _changeValue(BuildContext context) async {
    final bloc = context.read<RecordReviewStepBloc>();
    final result = await RecordFlow.changeRecordValue(
      context,
      setup: bloc.state.setup,
    );
    if (result == null || bloc.isClosed) return;
    bloc.add(RecordReviewStepValueChanged(result: result));
  }

  /// The second step, to change a debt's or credit's description.
  Future<void> _changeDescription(BuildContext context) async {
    final bloc = context.read<RecordReviewStepBloc>();
    final setup = bloc.state.setup;
    final current = setup.draft;
    if (current is! OweRecordDraft) return;

    final draft = await RecordFlow.changeOweRecordDescription(
      context,
      debtor: setup.debtor,
      draft: current,
      isEditingRecord: setup.isEditingRecord,
    );
    if (draft == null || bloc.isClosed) return;
    bloc.add(
      RecordReviewStepDescriptionChanged(description: draft.description),
    );
  }

  /// "Outra data": the date picker, in the app's pt-BR, up to today.
  Future<void> _pickDate(BuildContext context) async {
    final bloc = context.read<RecordReviewStepBloc>();
    final state = bloc.state;
    final lastDate = state.today;
    var initialDate = RecordDateOption.dayOf(state.date);
    if (initialDate.isAfter(lastDate)) initialDate = lastDate;
    if (initialDate.isBefore(firstDate)) initialDate = firstDate;

    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
    );
    if (picked == null || bloc.isClosed) return;
    bloc.add(RecordReviewStepDatePicked(date: picked));
  }

  /// "Editar a repetição", from the note of a record a recurrence created
  /// (`EditarOcorrencia`): opens the recurrence; back here, the note reads
  /// it as saved.
  Future<void> _editSourceRecurrence(BuildContext context) async {
    final bloc = context.read<RecordReviewStepBloc>();
    final source = bloc.state.setup.sourceRecurrence;
    if (source == null) return;
    final result = await EditRecurringRecordContainer.open(
      context,
      recurrence: source,
      debtor: bloc.state.debtor,
    );
    if (result == null || bloc.isClosed || !context.mounted) return;
    bloc.add(
      RecordReviewStepSourceRecurrenceEdited(recurrence: result.recurrence),
    );
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(result.message)));
  }

  /// "Repetir": the sheet with the three choices (`AnotarRepeticao`).
  Future<void> _chooseRepetition(BuildContext context) async {
    final bloc = context.read<RecordReviewStepBloc>();
    final state = bloc.state;
    final repetition = await RepeatRecordSheet.show(
      context,
      initial: state.repetition,
      startDate: state.date,
      amount: state.amount,
    );
    if (repetition == null || bloc.isClosed) return;
    bloc.add(RecordReviewStepRepetitionChosen(repetition: repetition));
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<RecordReviewStepBloc, RecordReviewStepState>(
      listenWhen: (previous, current) =>
          previous.saveStatus != current.saveStatus ||
          previous.deleteStatus != current.deleteStatus ||
          previous.favoriteChange != current.favoriteChange ||
          previous.favoriteChangeError != current.favoriteChangeError,
      listener: _listen,
      builder: (context, state) {
        final isEditing = state.isEditingRecord;
        return Scaffold(
          appBar: RecordFlowAppBar(
            title: isEditing ? 'Editar anotação' : 'Nova anotação',
            leading: RecordFlowLeading.back,
            stepper: isEditing
                ? _Nickname(state.debtor.nickname)
                : RecordStepper(
                    steps: RecordStep.stepsFor(state.kind),
                    current: RecordStep.review,
                  ),
          ),
          body: Column(
            children: [
              Expanded(
                child: RecordReviewStepBody(
                  state: state,
                  onValueTap: () => _changeValue(context),
                  onDescriptionTap: () => _changeDescription(context),
                  onOtherDatePressed: () => _pickDate(context),
                  onRepeatTap: () => _chooseRepetition(context),
                  onEditSourceRecurrence: () => _editSourceRecurrence(context),
                ),
              ),
              RecordFlowFooter(
                label: isEditing ? 'Salvar alterações' : 'Anotar',
                shortLabel: isEditing ? 'Salvar' : null,
                icon: isEditing ? null : Icons.check,
                onPressed: !state.canSave
                    ? null
                    : () => context.read<RecordReviewStepBloc>().add(
                        const RecordReviewStepSaveRequested(),
                      ),
                leading: isEditing
                    ? _DeleteButton(
                        onPressed: !state.canDelete
                            ? null
                            : () => context.read<RecordReviewStepBloc>().add(
                                const RecordReviewStepDeleteRequested(),
                              ),
                      )
                    : null,
              ),
            ],
          ),
        );
      },
    );
  }
}

/// "Excluir" in the footer when editing: a text button in the error color,
/// with the trash icon (`EditarRegistro`).
class _DeleteButton extends StatelessWidget {
  final VoidCallback? onPressed;

  const _DeleteButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      style: TextButton.styleFrom(
        foregroundColor: Theme.of(context).colorScheme.error,
        textStyle: OweMeTextStyles.botaoTexto,
        padding: const EdgeInsets.symmetric(horizontal: OweMeSpacing.s12),
      ),
      onPressed: onPressed,
      icon: const Icon(Icons.delete_outline, size: 20),
      label: const Text('Excluir'),
    );
  }
}

/// Whose record is being edited, under "Editar anotação" (`EditarRegistro`).
class _Nickname extends StatelessWidget {
  final String nickname;

  const _Nickname(this.nickname);

  @override
  Widget build(BuildContext context) {
    return Text(
      nickname,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: OweMeTextStyles.secundario.copyWith(
        color: context.neutralColors.tinta2,
      ),
    );
  }
}
