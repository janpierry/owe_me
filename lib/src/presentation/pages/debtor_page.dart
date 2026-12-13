import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/entities/monetary_record.dart';
import 'package:owe_me/src/presentation/blocs/debtor/debtor_bloc.dart';
import 'package:owe_me/src/presentation/containers/debtor_container.dart';
import 'package:owe_me/src/presentation/containers/edit_person_sheet_container.dart';
import 'package:owe_me/src/presentation/containers/home_container.dart';
import 'package:owe_me/src/presentation/containers/recurring_records/recurring_records_container.dart';
import 'package:owe_me/src/presentation/models/edit_person_result.dart';
import 'package:owe_me/src/presentation/navigation/record_flow.dart';
import 'package:owe_me/src/presentation/widgets/debtor_page/debtor_body.dart';
import 'package:owe_me/src/presentation/widgets/debtor_page/remove_debtor_monetary_record_confirmation_dialog.dart';
import 'package:owe_me/src/presentation/widgets/shared/generated_records_listener.dart';
import 'package:owe_me/src/domain/entities/recurring_owe_record.dart';

/// A person's page: their balance, their history by month, and "Anotar"
/// with them preselected (`docs/design/proposta.md` §3.1 and §5, "Pessoa").
class DebtorPage extends StatelessWidget {
  final Debtor debtor;

  const DebtorPage({super.key, required this.debtor});

  void _listen(BuildContext context, DebtorState state) {
    if (state is DebtorRemoveMonetaryRecordSuccess) {
      _refreshHomeAndDebtorPages(context, state.updatedDebtor);
      _showSnackbar(context, 'Anotação excluída');
    } else if (state is DebtorRemoveMonetaryRecordError) {
      // The failure's own message is a developer's, in English.
      _showSnackbar(
        context,
        'Não foi possível excluir a anotação. Tente de novo.',
      );
    }
  }

  /// Opens the "Editar pessoa" sheet. A rename rebuilds Home and this page
  /// with the new nickname; a delete goes back to Home.
  Future<void> _editPerson(BuildContext context, Debtor person) async {
    final result = await EditPersonSheetContainer.show(context, person: person);
    if (!context.mounted) return;
    switch (result) {
      case PersonRenamed(person: final renamed):
        _refreshHomeAndDebtorPages(context, renamed);
        _showSnackbar(context, 'Pessoa salva');
      case PersonDeleted():
        _showSnackbar(context, 'Pessoa excluída');
        _navigateToHomePage(context);
      case null:
        break;
    }
  }

  /// Opens the record flow with [person] chosen. A record saved for them
  /// comes back here and refreshes the page; one saved for someone else
  /// leaves it as it was.
  Future<void> _newRecord(BuildContext context, Debtor person) async {
    final bloc = context.read<DebtorBloc>();
    final result = await RecordFlow.start(context, debtor: person);
    if (result == null || result.debtor.id != person.id) return;
    _refresh(bloc, result.debtor);
  }

  /// Opens [record], a debt, credit or payment, on the review, filled in, to
  /// edit it (`EditarRegistro`): the user changes only what they need, then
  /// saves, and comes back here with the new balance.
  Future<void> _editRecord(
    BuildContext context,
    Debtor person,
    MonetaryRecord record,
  ) async {
    final bloc = context.read<DebtorBloc>();
    final sourceRecurrence = _sourceRecurrenceOf(bloc.state, record);
    final result = await RecordFlow.editRecord(
      context,
      record: record,
      debtor: person,
      sourceRecurrence: sourceRecurrence,
    );
    if (result == null) {
      // Its recurrence may have been edited or ended from the review.
      if (sourceRecurrence != null && !bloc.isClosed) {
        bloc.add(const DebtorRefreshRequested());
      }
      return;
    }
    _refresh(bloc, result.debtor);
  }

  /// The recurrence [record] came from, among the ones the history loaded.
  RecurringOweRecord? _sourceRecurrenceOf(
    DebtorState state,
    MonetaryRecord record,
  ) {
    if (record is! OweRecord) return null;
    final id = record.recurrenceId;
    if (id == null || state is! DebtorMonetaryRecordHistoryLoaded) return null;
    for (final recurrence in state.recurrences) {
      if (recurrence.id == id) return recurrence;
    }
    return null;
  }

  /// Opens [person]'s "Repetições" (`PessoaRepeticoes`). Back here, the
  /// history reloads: a recurrence edited or ended there changes how its
  /// records read.
  Future<void> _openRecurrences(BuildContext context, Debtor person) async {
    final bloc = context.read<DebtorBloc>();
    await RecurringRecordsContainer.open(context, debtor: person);
    if (bloc.isClosed) return;
    bloc.add(const DebtorRefreshRequested());
  }

  /// Shows [person]'s new balance and reloads their history. Home reloads on
  /// its own when the user goes back to it.
  void _refresh(DebtorBloc bloc, Debtor person) {
    if (bloc.isClosed) return;
    bloc.add(DebtorPageInitialized(debtor: person));
  }

  /// Asks before removing [record]. Until #61 brings "Desfazer", removing is
  /// final, so it stays behind a long press and this dialog.
  Future<void> _confirmRecordRemoval(
    BuildContext context,
    MonetaryRecord record,
  ) {
    final bloc = context.read<DebtorBloc>();
    return showDialog(
      context: context,
      builder: (context) => RemoveDebtorMonetaryRecordConfirmationDialog(
        onRemoveMonetaryRecordPressed: () => bloc.add(
          DebtorRemoveMonetaryRecordRequested(monetaryRecord: record),
        ),
      ),
    );
  }

  void _showSnackbar(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _navigateToHomePage(BuildContext context) {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (context) => const HomeContainer()),
      (route) => false,
    );
  }

  void _refreshHomeAndDebtorPages(BuildContext context, Debtor updatedDebtor) {
    _navigateToHomePage(context);
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => DebtorContainer(debtor: updatedDebtor),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Recurring records created on start or resume change the balance and
    // the history shown here.
    return GeneratedRecordsListener(
      onGenerated: (_) =>
          context.read<DebtorBloc>().add(const DebtorRefreshRequested()),
      child: BlocConsumer<DebtorBloc, DebtorState>(
        listener: _listen,
        buildWhen: (previous, current) => current is DebtorPageState,
        builder: (context, state) {
          if (state is DebtorPageLoaded) {
            final person = state.debtor;
            return DebtorBody(
              debtor: person,
              onEditPersonPressed: () => _editPerson(context, person),
              onNewRecordPressed: () => _newRecord(context, person),
              onRecordTap: (record) => _editRecord(context, person, record),
              onRecordLongPress: (record) =>
                  _confirmRecordRemoval(context, record),
              onRecurrencesPressed: () => _openRecurrences(context, person),
            );
          }
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        },
      ),
    );
  }
}
