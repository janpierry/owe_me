import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:owe_me/src/core/presentation/design_system/neutral_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_spacing.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_text_styles.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/presentation/blocs/home_debtors/home_debtors_bloc.dart';
import 'package:owe_me/src/presentation/containers/debtor_container.dart';
import 'package:owe_me/src/presentation/containers/new_person_sheet_container.dart';
import 'package:owe_me/src/presentation/navigation/record_flow.dart';
import 'package:owe_me/src/presentation/widgets/home_page/home_body.dart';
import 'package:owe_me/src/presentation/widgets/home_page/home_empty_state.dart';
import 'package:owe_me/src/presentation/widgets/home_page/home_error_state.dart';
import 'package:owe_me/src/presentation/widgets/shared/generated_records_listener.dart';
import 'package:owe_me/src/presentation/widgets/shared/new_record_fab.dart';
import 'package:owe_me/src/presentation/widgets/shared/route_return_listener.dart';

/// The Home: who owes you and whom you owe at a glance, with "Anotar" in the
/// thumb zone (`docs/design/proposta.md` §3.1 and §5, "Home").
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  /// Opens the "Nova pessoa" sheet; the saved person joins the list without
  /// reloading it.
  Future<void> _addPerson(BuildContext context) async {
    final bloc = context.read<HomeDebtorsBloc>();
    final person = await NewPersonSheetContainer.show(context);
    if (person != null) bloc.add(HomeDebtorAdded(debtor: person));
  }

  void _openPerson(BuildContext context, Debtor person) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (context) => DebtorContainer(debtor: person)),
    );
  }

  /// Loads the people again: "Tentar de novo", or back on Home.
  void _reload(BuildContext context) {
    context.read<HomeDebtorsBloc>().add(HomeLoadDebtorsRequested());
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
      onReturn: () => _reload(context),
      // Recurring records created on start or resume change balances too.
      child: GeneratedRecordsListener(
        onGenerated: (_) => _reload(context),
        child: BlocBuilder<HomeDebtorsBloc, HomeDebtorsState>(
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
                  onFirstRecord: () => RecordFlow.start(context),
                  onAddPerson: () => _addPerson(context),
                ),
                HomeDebtorsLoaded(:final debtors, :final summary) => HomeBody(
                  summary: summary,
                  people: debtors,
                  onAddPerson: () => _addPerson(context),
                  onPersonTap: (person) => _openPerson(context, person),
                ),
                HomeDebtorsError() => HomeErrorState(
                  onRetry: () => _reload(context),
                ),
                HomeDebtorsInitial() || HomeDebtorsLoading() => const Center(
                  child: CircularProgressIndicator(),
                ),
              },
              // A record saved from here comes back to Home with its
              // confirmation snackbar. The theme's snackbars float, and a floating
              // snackbar sits above this button (`HomeConfirmado`).
              floatingActionButton: _showsNewRecordButton(state)
                  ? NewRecordFab(onPressed: () => RecordFlow.start(context))
                  : null,
              floatingActionButtonLocation: NewRecordFab.location,
            );
          },
        ),
      ),
    );
  }
}
