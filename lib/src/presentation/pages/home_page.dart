import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:owe_me/src/core/presentation/design_system/neutral_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_spacing.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_text_styles.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/presentation/blocs/home_debtors/home_debtors_bloc.dart';
import 'package:owe_me/src/presentation/containers/debtor_container.dart';
import 'package:owe_me/src/presentation/containers/new_person_sheet_container.dart';
import 'package:owe_me/src/presentation/models/record_flow/record_flow_result.dart';
import 'package:owe_me/src/presentation/navigation/record_flow.dart';
import 'package:owe_me/src/presentation/widgets/home_page/home_body.dart';
import 'package:owe_me/src/presentation/widgets/home_page/home_empty_state.dart';
import 'package:owe_me/src/presentation/widgets/home_page/home_error_state.dart';
import 'package:owe_me/src/presentation/widgets/shared/generated_records_listener.dart';
import 'package:owe_me/src/presentation/widgets/shared/new_record_fab.dart';
import 'package:owe_me/src/presentation/widgets/shared/route_return_listener.dart';
import 'package:owe_me/src/presentation/widgets/shared/undo_snack_bar.dart';

/// The Home: who owes you and whom you owe at a glance, with "Anotar" in the
/// thumb zone (`docs/design/proposta.md` §3.1 and §5, "Home").
///
/// A record saved from here comes back with its confirmation snackbar, whose
/// "Desfazer" deletes it, and its person's row tinted for a moment
/// (`HomeConfirmado`).
class HomePage extends StatefulWidget {
  /// How long the row of the person just saved for stays tinted before it
  /// fades out.
  static const Duration highlightDuration = Duration(seconds: 2);

  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  /// The person a record was just saved for, whose row is tinted.
  int? _highlightedPersonId;
  Timer? _highlightTimer;

  @override
  void dispose() {
    _highlightTimer?.cancel();
    super.dispose();
  }

  /// Opens the record flow. A saved record comes back here: Home reloads
  /// (see [build]), tints its person's row and confirms it, with "Desfazer".
  Future<void> _newRecord() async {
    final bloc = context.read<HomeDebtorsBloc>();
    final result = await RecordFlow.start(context);
    if (!mounted) return;
    switch (result) {
      case RecordAdded():
        _highlight(result.debtor);
        UndoSnackBar.show(
          context,
          message: result.confirmation,
          onUndo: () {
            if (bloc.isClosed) return;
            bloc.add(HomeRecordSaveUndoRequested(saved: result));
          },
        );
      // Taking a recurrence back is more than deleting a record: no
      // "Desfazer".
      case RecurrenceStarted():
        _highlight(result.debtor);
        _showSnackBar(result.confirmation);
      case RecordEdited() || RecordDeleted() || null:
        break;
    }
  }

  void _highlight(Debtor person) {
    _highlightTimer?.cancel();
    setState(() => _highlightedPersonId = person.id);
    _highlightTimer = Timer(HomePage.highlightDuration, () {
      if (mounted) setState(() => _highlightedPersonId = null);
    });
  }

  /// Opens the "Nova pessoa" sheet; the saved person joins the list without
  /// reloading it.
  Future<void> _addPerson() async {
    final bloc = context.read<HomeDebtorsBloc>();
    final person = await NewPersonSheetContainer.show(context);
    if (person != null) bloc.add(HomeDebtorAdded(debtor: person));
  }

  void _openPerson(Debtor person) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (context) => DebtorContainer(debtor: person)),
    );
  }

  /// Loads the people again: "Tentar de novo", or back on Home.
  void _reload() {
    context.read<HomeDebtorsBloc>().add(HomeLoadDebtorsRequested());
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  /// "Anotar" shows whenever the list may have people. The empty and error
  /// states have their own action instead.
  static bool _showsNewRecordButton(HomeDebtorsState state) => switch (state) {
    HomeDebtorsLoaded(debtors: []) || HomeDebtorsError() => false,
    _ => true,
  };

  @override
  Widget build(BuildContext context) {
    // Back on Home, a balance may have changed: the record flow saved one, or
    // a person's page did.
    return RouteReturnListener(
      onReturn: _reload,
      // Recurring records created on start or resume change balances too.
      child: GeneratedRecordsListener(
        onGenerated: (_) => _reload(),
        child: BlocConsumer<HomeDebtorsBloc, HomeDebtorsState>(
          listenWhen: (previous, current) => current is HomeRecordUndoFailed,
          listener: (context, state) =>
              _showSnackBar('Não foi possível desfazer.'),
          buildWhen: (previous, current) => current is! HomeRecordUndoFailed,
          builder: (context, state) {
            return Scaffold(
              appBar: AppBar(
                centerTitle: false,
                titleSpacing: OweMeSpacing.screenMargin,
                title: Text(
                  'OweMe',
                  style: OweMeTextStyles.marca.copyWith(
                    color: context.neutralColors.tinta,
                  ),
                ),
              ),
              body: switch (state) {
                // The first record creates its person on the way; Home
                // reloads when the user comes back (`PrimeiraAnotacao`).
                HomeDebtorsLoaded(debtors: []) => HomeEmptyState(
                  onFirstRecord: _newRecord,
                  onAddPerson: _addPerson,
                ),
                HomeDebtorsLoaded(:final debtors, :final summary) => HomeBody(
                  summary: summary,
                  people: debtors,
                  onAddPerson: _addPerson,
                  onPersonTap: _openPerson,
                  highlightedPersonId: _highlightedPersonId,
                ),
                HomeDebtorsError() => HomeErrorState(onRetry: _reload),
                HomeDebtorsInitial() ||
                HomeDebtorsLoading() ||
                // Never built: see buildWhen.
                HomeRecordUndoFailed() => const Center(
                  child: CircularProgressIndicator(),
                ),
              },
              // The theme's snackbars float, and a floating snackbar sits above
              // this button (`HomeConfirmado`).
              floatingActionButton: _showsNewRecordButton(state)
                  ? NewRecordFab(onPressed: _newRecord)
                  : null,
              floatingActionButtonLocation: NewRecordFab.location,
            );
          },
        ),
      ),
    );
  }
}
