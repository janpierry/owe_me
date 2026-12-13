import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:owe_me/src/core/presentation/design_system/accent_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/neutral_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_sizes.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_spacing.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_text_styles.dart';
import 'package:owe_me/src/core/presentation/formatters/money_formatter.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/presentation/blocs/edit_recurring_record/edit_recurring_record_bloc.dart';
import 'package:owe_me/src/presentation/models/enums/record_kind.dart';
import 'package:owe_me/src/presentation/models/recurrence_edit_result.dart';
import 'package:owe_me/src/presentation/validation_mappers/amount_validation_mapper.dart';
import 'package:owe_me/src/presentation/validation_mappers/description_validation_mapper.dart';
import 'package:owe_me/src/presentation/validation_mappers/recurrence_validation_mapper.dart';
import 'package:owe_me/src/presentation/widgets/record_flow/record_field_error.dart';
import 'package:owe_me/src/presentation/widgets/record_flow/record_flow_app_bar.dart';
import 'package:owe_me/src/presentation/widgets/record_flow/value_step/record_amount_field.dart';
import 'package:owe_me/src/presentation/widgets/recurring_records/end_recurrence_dialog.dart';
import 'package:owe_me/src/presentation/widgets/recurring_records/month_count_stepper.dart';
import 'package:owe_me/src/presentation/widgets/recurring_records/recurrence_info_note.dart';
import 'package:owe_me/src/presentation/widgets/recurring_records/recurrence_labels.dart';
import 'package:owe_me/src/presentation/widgets/shared/owe_me_bottom_action_area.dart';

/// "Editar repetição" (`EditarRepeticao`, `docs/design/proposta.md` §3.7 C):
/// the amount (with "Antes: R$ X" once it changes), the description, the
/// day of the month and "Até quando" of an active recurrence. A note says
/// the changes start at the next record and the ones already created keep
/// their amount.
///
/// "Salvar" saves the new terms; "Encerrar" asks, then ends it. Either one
/// closes the page with its [RecurrenceEditResult].
class EditRecurringRecordPage extends StatefulWidget {
  /// Whose recurrence it is, for the header ("Ana Paula · Me deve").
  final Debtor debtor;

  const EditRecurringRecordPage({super.key, required this.debtor});

  @override
  State<EditRecurringRecordPage> createState() =>
      _EditRecurringRecordPageState();
}

class _EditRecurringRecordPageState extends State<EditRecurringRecordPage> {
  // The keyboard's key goes from the amount to the description, then to the
  // day, whose ✓ closes it (#43).
  final _amountFocus = FocusNode();
  final _descriptionFocus = FocusNode();
  final _dayFocus = FocusNode();
  late final TextEditingController _description;
  late final TextEditingController _day;

  @override
  void initState() {
    super.initState();
    final state = context.read<EditRecurringRecordBloc>().state;
    _description = TextEditingController(text: state.description.value);
    _day = TextEditingController(text: '${state.day.value ?? ''}');
  }

  @override
  void dispose() {
    _amountFocus.dispose();
    _descriptionFocus.dispose();
    _dayFocus.dispose();
    _description.dispose();
    _day.dispose();
    super.dispose();
  }

  void _listen(BuildContext context, EditRecurringRecordState state) {
    switch (state.status) {
      case EditRecurringRecordStatus.saved:
        Navigator.of(context).pop(RecurrenceSaved(state.result!));
      case EditRecurringRecordStatus.ended:
        Navigator.of(context).pop(RecurrenceEnded(state.result!));
      case EditRecurringRecordStatus.saveFailed:
        _showSnackBar(context, 'Não foi possível salvar a repetição.');
      case EditRecurringRecordStatus.endFailed:
        _showSnackBar(context, 'Não foi possível encerrar a repetição.');
      case EditRecurringRecordStatus.editing ||
          EditRecurringRecordStatus.saving ||
          EditRecurringRecordStatus.ending:
        break;
    }
  }

  void _showSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _confirmEnd(BuildContext context) async {
    final bloc = context.read<EditRecurringRecordBloc>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) =>
          EndRecurrenceDialog(recordedCount: bloc.state.recordedCount),
    );
    if (confirmed != true || bloc.isClosed) return;
    bloc.add(const EditRecurringRecordEndRequested());
  }

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<EditRecurringRecordBloc>();
    return BlocConsumer<EditRecurringRecordBloc, EditRecurringRecordState>(
      listenWhen: (previous, current) => previous.status != current.status,
      listener: _listen,
      builder: (context, state) {
        final kind = RecordKind.fromOweType(state.recurrence.oweType);
        final savedAmount = state.recurrence.amount.value;
        return Scaffold(
          appBar: RecordFlowAppBar(
            title: 'Editar repetição',
            leading: RecordFlowLeading.back,
            subtitle: '${widget.debtor.nickname} · ${kind.label}',
          ),
          body: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    OweMeSpacing.screenMargin,
                    OweMeSpacing.s12,
                    OweMeSpacing.screenMargin,
                    OweMeSpacing.s16,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: OweMeSpacing.s20,
                    children: [
                      _Field(
                        label: 'Valor',
                        error: state.amount.showError
                            ? state.amount.failure?.uiMessage
                            : null,
                        // Only once the amount differs from the saved one,
                        // as drawn.
                        after: state.amount.value == savedAmount
                            ? null
                            : 'Antes: ${MoneyFormatter.toStringCurrency(savedAmount)}',
                        child: RecordAmountField(
                          amount: state.amount.value,
                          focusNode: _amountFocus,
                          hasError:
                              state.amount.showError && !state.amount.isValid,
                          onChanged: (amount) => bloc.add(
                            EditRecurringRecordAmountChanged(amount: amount),
                          ),
                          textInputAction: TextInputAction.next,
                          onSubmitted: _descriptionFocus.requestFocus,
                        ),
                      ),
                      _Field(
                        label: 'Descrição',
                        error: state.description.showError
                            ? state.description.failure?.uiMessage
                            : null,
                        child: TextField(
                          controller: _description,
                          focusNode: _descriptionFocus,
                          textCapitalization: TextCapitalization.sentences,
                          textInputAction: TextInputAction.next,
                          onEditingComplete: _dayFocus.requestFocus,
                          decoration: const InputDecoration(
                            hintText: 'Sem descrição',
                          ),
                          onChanged: (text) => bloc.add(
                            EditRecurringRecordDescriptionChanged(
                              description: text,
                            ),
                          ),
                        ),
                      ),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: OweMeSpacing.s12,
                        children: [
                          SizedBox(
                            width: 150,
                            child: _Field(
                              label: 'Dia do mês',
                              child: _DayField(
                                controller: _day,
                                focusNode: _dayFocus,
                                hasError:
                                    state.day.showError && !state.day.isValid,
                                onChanged: (text) => bloc.add(
                                  EditRecurringRecordDayChanged(text: text),
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: _Field(
                              label: 'Até quando',
                              child: _EndSelector(
                                hasEnd: state.hasEnd,
                                onChanged: (hasEnd) => bloc.add(
                                  EditRecurringRecordEndChanged(hasEnd: hasEnd),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (state.day.showError && state.day.failure != null) ...[
                        RecordFieldError(message: state.day.failure!.uiMessage),
                      ],
                      if (state.hasEnd) _MonthsSection(state: state),
                      RecurrenceInfoNote(
                        text: TextSpan(
                          text: RecurrenceLabels.editNote(
                            nextDate: state.nextDate,
                            recordedCount: state.recordedCount,
                            recordedMonths: state.recordedMonths,
                            amountBefore: state.recurrence.amount.value,
                            endsNow: state.endsNow,
                            limit: state.months,
                            today: state.today,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              _Footer(
                onEnd: state.isBusy ? null : () => _confirmEnd(context),
                onSave: state.isBusy
                    ? null
                    : () => bloc.add(const EditRecurringRecordSaveRequested()),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// A label over its control, then an optional line ([after]) and the
/// field's error.
class _Field extends StatelessWidget {
  final String label;
  final Widget child;
  final String? after;
  final String? error;

  const _Field({
    required this.label,
    required this.child,
    this.after,
    this.error,
  });

  @override
  Widget build(BuildContext context) {
    final neutral = context.neutralColors;
    final error = this.error;
    final after = this.after;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        Text(
          label,
          style: OweMeTextStyles.rotulo.copyWith(
            fontWeight: FontWeight.w600,
            color: error == null
                ? neutral.tinta2
                : Theme.of(context).colorScheme.error,
          ),
        ),
        child,
        if (after != null)
          Text(
            after,
            style: OweMeTextStyles.secundario.copyWith(color: neutral.tinta2),
          ),
        if (error != null) RecordFieldError(message: error),
      ],
    );
  }
}

/// "Todo dia 10": the day of the month, two digits at most.
class _DayField extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final bool hasError;
  final ValueChanged<String> onChanged;

  const _DayField({
    required this.controller,
    required this.focusNode,
    required this.hasError,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      label: 'Dia do mês',
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        keyboardType: TextInputType.number,
        // The last field: "Até quando" is still below it, so its ✓ closes
        // the keyboard rather than saving.
        textInputAction: TextInputAction.done,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(2),
        ],
        onChanged: onChanged,
        decoration: InputDecoration(
          prefixText: 'Todo dia ',
          prefixStyle: OweMeTextStyles.corpo.copyWith(
            fontWeight: FontWeight.w400,
            color: context.neutralColors.tinta2,
          ),
          enabledBorder: hasError
              ? theme.inputDecorationTheme.errorBorder
              : null,
          focusedBorder: hasError
              ? theme.inputDecorationTheme.focusedErrorBorder
              : null,
        ),
      ),
    );
  }
}

/// "Sem fim" | "Por meses", in one pill; the one that is on has a light
/// blue background and a ✓.
class _EndSelector extends StatelessWidget {
  final bool hasEnd;
  final ValueChanged<bool> onChanged;

  const _EndSelector({required this.hasEnd, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final neutral = context.neutralColors;
    final accent = context.accentColors;
    return SegmentedButton<bool>(
      segments: const [
        ButtonSegment(value: false, label: Text('Sem fim')),
        ButtonSegment(value: true, label: Text('Por meses')),
      ],
      selected: {hasEnd},
      selectedIcon: const Icon(Icons.check, size: 18),
      expandedInsets: EdgeInsets.zero,
      onSelectionChanged: (selection) => onChanged(selection.single),
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(
          Size.fromHeight(OweMeSizes.chip),
        ),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: OweMeSpacing.s4),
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
    );
  }
}

/// With "Por meses": − / + and the date of the last record.
class _MonthsSection extends StatelessWidget {
  final EditRecurringRecordState state;

  const _MonthsSection({required this.state});

  @override
  Widget build(BuildContext context) {
    final lastDate = state.lastDate;
    return Column(
      spacing: 6,
      children: [
        MonthCountStepper(
          count: state.months,
          min: state.minMonths,
          onChanged: (months) => context.read<EditRecurringRecordBloc>().add(
            EditRecurringRecordMonthsChanged(months: months),
          ),
        ),
        if (lastDate != null)
          Text(
            'Última: ${RecurrenceLabels.fullDate(lastDate)}',
            style: OweMeTextStyles.secundario.copyWith(
              color: context.neutralColors.tinta2,
            ),
          ),
      ],
    );
  }
}

/// "Encerrar" in red, and "Salvar" taking the rest of the strip
/// (`EditarRepeticao`).
class _Footer extends StatelessWidget {
  final VoidCallback? onEnd;
  final VoidCallback? onSave;

  const _Footer({required this.onEnd, required this.onSave});

  @override
  Widget build(BuildContext context) {
    final neutral = context.neutralColors;
    final error = Theme.of(context).colorScheme.error;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: neutral.superficie,
        border: Border(top: BorderSide(color: neutral.fio)),
      ),
      child: OweMeBottomActionArea(
        child: Row(
          spacing: OweMeSpacing.s8,
          children: [
            TextButton.icon(
              onPressed: onEnd,
              icon: const Icon(Icons.close, size: 20),
              label: const Text('Encerrar'),
              style: TextButton.styleFrom(
                foregroundColor: error,
                textStyle: OweMeTextStyles.botaoTexto,
                minimumSize: const Size(0, OweMeSizes.minTouchTarget),
                padding: const EdgeInsets.symmetric(
                  horizontal: OweMeSpacing.s12,
                ),
              ),
            ),
            Expanded(
              child: SizedBox(
                height: OweMeSizes.bottomActionButton,
                child: FilledButton(
                  onPressed: onSave,
                  child: const Text('Salvar'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
