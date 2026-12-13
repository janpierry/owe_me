import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:owe_me/src/core/presentation/design_system/neutral_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_spacing.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_text_styles.dart';
import 'package:owe_me/src/core/presentation/formatters/money_formatter.dart';
import 'package:owe_me/src/domain/validation/failures/nickname_validation_failures.dart';
import 'package:owe_me/src/presentation/blocs/record_flow/value_step/record_value_step_bloc.dart';
import 'package:owe_me/src/presentation/containers/new_person_sheet_container.dart';
import 'package:owe_me/src/presentation/models/enums/form_status.dart';
import 'package:owe_me/src/presentation/models/enums/record_kind.dart';
import 'package:owe_me/src/presentation/validation_mappers/amount_validation_mapper.dart';
import 'package:owe_me/src/presentation/validation_mappers/nickname_validation_mapper.dart';
import 'package:owe_me/src/presentation/widgets/person_sheets/new_person_sheet.dart';
import 'package:owe_me/src/presentation/widgets/record_flow/record_choice_chip.dart';
import 'package:owe_me/src/presentation/widgets/record_flow/record_field_error.dart';
import 'package:owe_me/src/presentation/widgets/record_flow/value_step/record_amount_field.dart';
import 'package:owe_me/src/presentation/widgets/record_flow/value_step/record_new_person_field.dart';
import 'package:owe_me/src/presentation/widgets/record_flow/value_step/record_person_chips.dart';
import 'package:owe_me/src/presentation/widgets/record_flow/value_step/record_type_buttons.dart';

/// The fields of the record flow's first step, top to bottom: what it was
/// (the type), how much, and with whom (`AnotarValor`, `AnotarErro`). With
/// nobody to choose yet, "with whom" is a name to type (`PrimeiraAnotacao`).
/// A payment adds the "Tudo" chip or its hint by the amount
/// (`AnotarValorPagou`, `AnotarPagouSemPessoa`).
class RecordValueStepBody extends StatelessWidget {
  static const _sideMargin = EdgeInsets.symmetric(
    horizontal: OweMeSpacing.screenMargin,
  );

  final RecordValueStepState state;
  final FocusNode amountFocusNode;

  /// The new person's name field, in the first record.
  final FocusNode newPersonFocusNode;

  const RecordValueStepBody({
    super.key,
    required this.state,
    required this.amountFocusNode,
    required this.newPersonFocusNode,
  });

  /// The "Nova pessoa" chip: the sheet saves the person, and the step selects
  /// them right away (#64). A nickname already taken offers `Usar <apelido>`,
  /// which selects that person instead.
  Future<void> _addPerson(BuildContext context) async {
    final bloc = context.read<RecordValueStepBloc>();
    final person = await NewPersonSheetContainer.show(
      context,
      onDuplicate: NewPersonDuplicateAction.use,
    );
    if (person != null) bloc.add(RecordValueStepPersonAdded(debtor: person));
  }

  /// Away from a debt or a payment only when the step allows it: from a
  /// review, the other family is dimmed.
  Set<RecordKind> get _enabledKinds => {
    for (final kind in RecordKind.values)
      if (state.mode.canChangeFamily || kind.isPayment == state.kind.isPayment)
        kind,
  };

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<RecordValueStepBloc>();
    final amountError = state.amount.showError
        ? state.amount.failure?.uiMessage
        : null;

    return SingleChildScrollView(
      padding: const EdgeInsets.only(top: 12, bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: _sideMargin,
            child: _Section(
              label: 'Tipo',
              child: RecordTypeButtons(
                selected: state.kind,
                enabled: _enabledKinds,
                onChanged: (kind) =>
                    bloc.add(RecordValueStepKindChanged(kind: kind)),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Padding(
            padding: _sideMargin,
            child: _Section(
              label: 'Valor',
              error: amountError,
              child: _AmountWithWholeBalance(
                state: state,
                field: RecordAmountField(
                  amount: state.amount.value,
                  hasError: amountError != null,
                  focusNode: amountFocusNode,
                  // While the people load, the step doesn't know yet whether
                  // the name comes next, which sets the keyboard's key: the
                  // page focuses the amount once they have loaded.
                  autofocus: state.debtorsStatus != FormStatus.loading,
                  onChanged: (amount) =>
                      bloc.add(RecordValueStepAmountChanged(amount: amount)),
                  // In the first record the name comes next; the name's ✓
                  // continues.
                  textInputAction: state.isFirstRecord
                      ? TextInputAction.next
                      : TextInputAction.done,
                  onSubmitted: state.isFirstRecord
                      ? newPersonFocusNode.requestFocus
                      : () =>
                            bloc.add(const RecordValueStepContinueRequested()),
                ),
                onWholeBalancePressed: () =>
                    bloc.add(const RecordValueStepWholeBalanceSelected()),
              ),
            ),
          ),
          const SizedBox(height: 20),
          if (state.isFirstRecord)
            Padding(
              padding: _sideMargin,
              child: _Section(
                label: state.kind.personQuestion,
                error: _newPersonError,
                child: RecordNewPersonField(
                  initialName: state.newPersonName.value,
                  hasError: _newPersonError != null,
                  focusNode: newPersonFocusNode,
                  onChanged: (name) =>
                      bloc.add(RecordValueStepNewPersonNameChanged(name: name)),
                  onSubmitted: () =>
                      bloc.add(const RecordValueStepContinueRequested()),
                ),
              ),
            )
          else
            _Section(
              label: state.kind.personQuestion,
              error: _debtorError,
              // The chips run to the screen's edges; the label and the error
              // keep the margins.
              padding: _sideMargin,
              child: RecordPersonChips(
                debtors: state.debtors,
                isSelected: state.isSelected,
                padding: _sideMargin,
                onSelected: state.canChangePerson
                    ? (debtor) => bloc.add(
                        RecordValueStepDebtorSelected(debtor: debtor),
                      )
                    : null,
                onAddPressed: state.canChangePerson
                    ? () => _addPerson(context)
                    : null,
              ),
            ),
        ],
      ),
    );
  }

  String? get _newPersonError {
    if (state.newPersonSaveFailed) {
      return 'Não foi possível salvar. Tente de novo.';
    }
    final name = state.newPersonName;
    final failure = name.failure;
    if (!name.showError || failure == null) return null;
    return switch (failure) {
      // The field has no "Apelido" label here, so the message names the
      // field the user sees.
      NicknameEmptyFailure() => 'Digite o nome da pessoa.',
      _ => failure.uiMessage,
    };
  }

  String? get _debtorError {
    if (state.showDebtorError) return 'Escolha uma pessoa.';
    if (state.debtorsStatus == FormStatus.error) {
      return 'Não foi possível carregar as pessoas.';
    }
    return null;
  }
}

/// The amount [field] and, in a payment, what fills in the whole balance
/// (`docs/design/proposta.md` §3.3):
/// - the "Tudo: R$ 95,00" chip beside it, once a person who owes you is
///   chosen (`AnotarValorPagou`);
/// - before any person is chosen, a line under it saying the chip comes with
///   them (`AnotarPagouSemPessoa`).
class _AmountWithWholeBalance extends StatelessWidget {
  static const String hint =
      'Escolha quem te pagou: aparece o “Tudo”, que preenche o saldo '
      'inteiro.';

  final RecordValueStepState state;
  final Widget field;
  final VoidCallback onWholeBalancePressed;

  const _AmountWithWholeBalance({
    required this.state,
    required this.field,
    required this.onWholeBalancePressed,
  });

  @override
  Widget build(BuildContext context) {
    final wholeBalance = state.wholeBalance;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // The field keeps its place in the tree as the chip comes and goes,
        // so it keeps its text and the keyboard.
        LayoutBuilder(
          builder: (context, constraints) => Row(
            // The chip sits on the field's underline.
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(child: field),
              if (wholeBalance != null) ...[
                const SizedBox(width: OweMeSpacing.s12),
                ConstrainedBox(
                  // A huge balance ends in "…" before it squeezes the field.
                  constraints: BoxConstraints(
                    maxWidth: constraints.maxWidth / 2,
                  ),
                  child: RecordChoiceChip(
                    label:
                        'Tudo: ${MoneyFormatter.toStringCurrency(wholeBalance)}',
                    isSelected: state.isWholeBalance,
                    onTap: onWholeBalancePressed,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (state.showsWholeBalanceHint) ...[
          const SizedBox(height: 6),
          Text(
            hint,
            style: OweMeTextStyles.secundario.copyWith(
              color: context.neutralColors.tinta2,
            ),
          ),
        ],
      ],
    );
  }
}

/// A field with its label above and, when there is one, its error below.
/// The label turns red with the error (`AnotarErro`).
class _Section extends StatelessWidget {
  final String label;
  final String? error;
  final Widget child;

  /// Around the label and the error only.
  final EdgeInsetsGeometry padding;

  const _Section({
    required this.label,
    required this.child,
    this.error,
    this.padding = EdgeInsets.zero,
  });

  @override
  Widget build(BuildContext context) {
    final error = this.error;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: padding,
          child: Text(
            label,
            style: OweMeTextStyles.rotulo.copyWith(
              fontWeight: FontWeight.w600,
              color: error != null
                  ? Theme.of(context).colorScheme.error
                  : context.neutralColors.tinta2,
            ),
          ),
        ),
        const SizedBox(height: 6),
        child,
        if (error != null) ...[
          const SizedBox(height: 6),
          Padding(
            padding: padding,
            child: RecordFieldError(message: error),
          ),
        ],
      ],
    );
  }
}
