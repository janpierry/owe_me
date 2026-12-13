import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:owe_me/src/presentation/blocs/record_flow/description_step/record_description_step_bloc.dart';
import 'package:owe_me/src/presentation/models/drafts/record_draft.dart';
import 'package:owe_me/src/presentation/models/enums/form_status.dart';
import 'package:owe_me/src/presentation/models/enums/record_step.dart';
import 'package:owe_me/src/presentation/models/record_flow/favorite_change.dart';
import 'package:owe_me/src/presentation/widgets/record_flow/description_step/record_description_step_body.dart';
import 'package:owe_me/src/presentation/widgets/record_flow/record_flow_app_bar.dart';
import 'package:owe_me/src/presentation/widgets/record_flow/record_flow_footer.dart';
import 'package:owe_me/src/presentation/widgets/record_flow/record_stepper.dart';
import 'package:owe_me/src/presentation/widgets/shared/undo_snack_bar.dart';

/// Where "Continuar" leads, with the draft now holding the description (or
/// none).
typedef RecordDescriptionStepContinued = void Function(
  BuildContext context,
  OweRecordDraft draft,
);

/// The record flow's second step, "Descrição" (`docs/design/proposta.md`
/// §3.3 and §5, "Passo 2"). Only debts and credits have it.
///
/// "Continuar" always reads the same: the description is optional. Tapping a
/// favorite puts its text in the field, focused, with the cursor at the end
/// and the keyboard open, so the user can go on typing; "Continuar" moves on
/// (#88). While the favorites are being edited, the field and "Continuar"
/// hide, and back leaves the editing first.
class RecordDescriptionStepPage extends StatefulWidget {
  final RecordDescriptionStepContinued onContinue;

  const RecordDescriptionStepPage({super.key, required this.onContinue});

  @override
  State<RecordDescriptionStepPage> createState() =>
      _RecordDescriptionStepPageState();
}

class _RecordDescriptionStepPageState extends State<RecordDescriptionStepPage> {
  /// The field's text. Typing flows from it to the bloc; the bloc's state
  /// writes to it only when a favorite is tapped ([_fillWith]), so what the
  /// user types is never written over.
  late final TextEditingController _descriptionController;
  final _descriptionFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    final description = context
        .read<RecordDescriptionStepBloc>()
        .state
        .description
        .value;
    _descriptionController = TextEditingController(text: description);
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    _descriptionFocusNode.dispose();
    super.dispose();
  }

  void _listen(BuildContext context, RecordDescriptionStepState state) {
    final messenger = ScaffoldMessenger.of(context);
    if (state.status == FormStatus.success) {
      // The snackbar of a favorite belongs to this step, not the next one.
      messenger.hideCurrentSnackBar();
      widget.onContinue(context, state.result);
    } else if (state.status == FormStatus.error) {
      _descriptionFocusNode.requestFocus();
    }

    final picked = state.pickedFavorite;
    if (picked != null) _fillWith(picked.description);

    final change = state.favoriteChange;
    if (change != null) {
      _showSnackBar(
        context,
        state,
        message: switch (change) {
          FavoriteSaved(:final favorite) =>
            '“${favorite.description}” salva nas favoritas',
          FavoriteRemoved(:final favorite) =>
            '“${favorite.description}” saiu das favoritas',
        },
        onUndo: () => context.read<RecordDescriptionStepBloc>().add(
          RecordDescriptionStepUndoRequested(change: change),
        ),
      );
    }

    final error = state.favoriteChangeError;
    if (error != null) {
      _showSnackBar(
        context,
        state,
        message: switch (error) {
          FavoriteChangeError.save => 'Não foi possível salvar a favorita.',
          FavoriteChangeError.remove => 'Não foi possível tirar a favorita.',
        },
      );
    }
  }

  /// A tapped favorite's [text] replaces the field's, ready for more: the
  /// cursor at the end, and the focus, which opens the keyboard.
  void _fillWith(String text) {
    _descriptionController.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    _descriptionFocusNode.requestFocus();
  }

  void _showSnackBar(
    BuildContext context,
    RecordDescriptionStepState state, {
    required String message,
    VoidCallback? onUndo,
  }) {
    // The footer is part of the body, so the snackbar keeps clear of it on
    // its own (`AnotarDescricaoEstrela`).
    final bottom = state.isEditingFavorites
        ? 16.0
        : RecordFlowFooter.height + 8;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          margin: EdgeInsets.fromLTRB(16, 0, 16, bottom),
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

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<RecordDescriptionStepBloc, RecordDescriptionStepState>(
      listenWhen: (previous, current) =>
          previous.status != current.status ||
          previous.pickedFavorite != current.pickedFavorite ||
          previous.favoriteChange != current.favoriteChange ||
          previous.favoriteChangeError != current.favoriteChangeError,
      listener: _listen,
      builder: (context, state) {
        final bloc = context.read<RecordDescriptionStepBloc>();
        final isEditingRecord = state.setup.isEditingRecord;
        return PopScope(
          canPop: !state.isEditingFavorites,
          onPopInvokedWithResult: (didPop, result) {
            if (didPop) return;
            bloc.add(
              const RecordDescriptionStepEditingChanged(isEditing: false),
            );
          },
          child: Scaffold(
            appBar: RecordFlowAppBar(
              title: isEditingRecord ? 'Editar anotação' : 'Nova anotação',
              leading: RecordFlowLeading.back,
              stepper: isEditingRecord
                  ? null
                  : RecordStepper(
                      steps: RecordStep.stepsFor(state.kind),
                      current: RecordStep.description,
                    ),
            ),
            body: Column(
              children: [
                Expanded(
                  child: RecordDescriptionStepBody(
                    state: state,
                    descriptionController: _descriptionController,
                    descriptionFocusNode: _descriptionFocusNode,
                  ),
                ),
                if (!state.isEditingFavorites)
                  RecordFlowFooter(
                    label: 'Continuar',
                    onPressed: () => bloc.add(
                      const RecordDescriptionStepContinueRequested(),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
