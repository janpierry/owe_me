import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:owe_me/src/presentation/blocs/record_flow/value_step/record_value_step_bloc.dart';
import 'package:owe_me/src/presentation/models/enums/form_status.dart';
import 'package:owe_me/src/presentation/models/enums/record_step.dart';
import 'package:owe_me/src/presentation/models/record_flow/record_value_step_setup.dart';
import 'package:owe_me/src/presentation/widgets/record_flow/record_flow_app_bar.dart';
import 'package:owe_me/src/presentation/widgets/record_flow/record_flow_footer.dart';
import 'package:owe_me/src/presentation/widgets/record_flow/record_stepper.dart';
import 'package:owe_me/src/presentation/widgets/record_flow/value_step/record_value_step_body.dart';

/// Where "Continuar" leads once every field of the first step is valid.
typedef RecordValueStepContinued = void Function(
  BuildContext context,
  RecordValueStepResult result,
);

/// The record flow's first step, "Valor": type, amount and person
/// (`docs/design/proposta.md` §5, "Passo 1").
///
/// "Continuar" is always enabled. With a field missing it shows the errors,
/// moves the focus to the first one, and stays.
///
/// With nobody to choose yet, it is the "Primeira anotação"
/// (`PrimeiraAnotacao`): the person is a name to type.
class RecordValueStepPage extends StatefulWidget {
  final RecordValueStepContinued onContinue;

  const RecordValueStepPage({super.key, required this.onContinue});

  @override
  State<RecordValueStepPage> createState() => _RecordValueStepPageState();
}

class _RecordValueStepPageState extends State<RecordValueStepPage> {
  final _amountFocusNode = FocusNode();
  final _newPersonFocusNode = FocusNode();

  @override
  void dispose() {
    _amountFocusNode.dispose();
    _newPersonFocusNode.dispose();
    super.dispose();
  }

  void _listen(BuildContext context, RecordValueStepState state) {
    if (state.status == FormStatus.success) {
      widget.onContinue(context, state.result);
    } else if (state.status == FormStatus.error) {
      _focusFirstError(state);
    }
  }

  /// Whether the user chose a person (a chip, or one "Nova pessoa" added)
  /// while the amount is still empty: it is what is left to type. Not the
  /// person the step starts with, nor the first record's new person.
  static bool _personChosenBeforeAmount(
    RecordValueStepState previous,
    RecordValueStepState current,
  ) =>
      previous.debtorsStatus == FormStatus.success &&
      !current.isFirstRecord &&
      previous.selectedDebtor?.id != current.selectedDebtor?.id &&
      !current.amount.isValid;

  void _focusFirstError(RecordValueStepState state) {
    if (!state.amount.isValid) {
      _amountFocusNode.requestFocus();
    } else if (state.isFirstRecord) {
      _newPersonFocusNode.requestFocus();
    } else {
      // Only the person is missing: close the keyboard so the chips and
      // their error are in view.
      _amountFocusNode.unfocus();
    }
  }

  /// Whether the people just loaded, or failed to. The amount waits for that
  /// to take the focus: a keyboard keeps the key it was opened with, and in
  /// the first record that key moves on to the name.
  static bool _peopleLoaded(
    RecordValueStepState previous,
    RecordValueStepState current,
  ) =>
      previous.debtorsStatus == FormStatus.loading &&
      current.debtorsStatus != FormStatus.loading;

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<RecordValueStepBloc, RecordValueStepState>(
          listenWhen: _peopleLoaded,
          // After the frame that builds the field with its key.
          listener: (context, state) =>
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) _amountFocusNode.requestFocus();
              }),
        ),
        // The focus goes back to the amount, so typing fills it in: a tap
        // other than a finger's (a mouse's, a stylus's) took it away. With an
        // amount typed, the focus and the keyboard stay as they are.
        BlocListener<RecordValueStepBloc, RecordValueStepState>(
          listenWhen: _personChosenBeforeAmount,
          listener: (context, state) => _amountFocusNode.requestFocus(),
        ),
      ],
      child: BlocConsumer<RecordValueStepBloc, RecordValueStepState>(
        listenWhen: (previous, current) => previous.status != current.status,
        listener: _listen,
        builder: (context, state) {
          final isEditing = state.mode == RecordValueStepMode.edit;
          return Scaffold(
            appBar: RecordFlowAppBar(
              title: isEditing
                  ? 'Editar anotação'
                  : state.isFirstRecord
                  ? 'Primeira anotação'
                  : 'Nova anotação',
              stepper: isEditing
                  ? null
                  : RecordStepper(
                      steps: RecordStep.stepsFor(state.kind),
                      current: RecordStep.value,
                    ),
            ),
            body: Column(
              children: [
                Expanded(
                  child: RecordValueStepBody(
                    state: state,
                    amountFocusNode: _amountFocusNode,
                    newPersonFocusNode: _newPersonFocusNode,
                  ),
                ),
                RecordFlowFooter(
                  label: 'Continuar',
                  onPressed: () => context.read<RecordValueStepBloc>().add(
                    const RecordValueStepContinueRequested(),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
