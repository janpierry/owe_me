import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/presentation/blocs/debtor/debtor_bloc.dart';
import 'package:owe_me/src/presentation/containers/debtor_container.dart';
import 'package:owe_me/src/presentation/containers/edit_person_sheet_container.dart';
import 'package:owe_me/src/presentation/containers/home_container.dart';
import 'package:owe_me/src/presentation/models/edit_person_result.dart';
import 'package:owe_me/src/presentation/widgets/debtor_page/debtor_body.dart';

class DebtorPage extends StatelessWidget {
  final Debtor debtor;

  const DebtorPage({super.key, required this.debtor});

  void _listen(BuildContext context, DebtorState state) {
    if (state is DebtorRemoveMonetaryRecordSuccess) {
      _refreshHomeAndDebtorPages(context, state.updatedDebtor);
      _showDebtorMonetaryRecordRemovedSnackbar(context);
    } else if (state is DebtorMonetaryRecordHistoryError) {
      _showErrorSnackbar(context, state.message);
    } else if (state is DebtorRemoveMonetaryRecordError) {
      _showErrorSnackbar(context, state.message);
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
        _showSnackbar(context, 'Pessoa editada com sucesso');
      case PersonDeleted():
        _showSnackbar(context, 'Pessoa excluída com sucesso');
        _navigateToHomePage(context);
      case null:
        break;
    }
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

  void _showDebtorMonetaryRecordRemovedSnackbar(BuildContext context) {
    _showSnackbar(context, 'Registro removido com sucesso');
  }

  void _showErrorSnackbar(BuildContext context, String message) {
    //TODO adapt this
    _showSnackbar(context, 'Erro: $message');
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<DebtorBloc, DebtorState>(
      listener: _listen,
      buildWhen: (previous, current) => current is DebtorPageState,
      builder: (context, state) {
        if (state is DebtorPageLoaded) {
          return DebtorBody(
            debtor: state.debtor,
            onEditPersonPressed: () => _editPerson(context, state.debtor),
          );
        }
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      },
    );
  }
}
