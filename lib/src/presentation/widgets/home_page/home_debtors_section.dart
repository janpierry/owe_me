import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/presentation/blocs/home_debtors/home_debtors_bloc.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_text_styles.dart';
import 'package:owe_me/src/presentation/containers/new_person_sheet_container.dart';
import 'package:owe_me/src/presentation/widgets/home_page/debtors_list.dart';

class HomeDebtorsSection extends StatelessWidget {
  final List<Debtor> debtors;

  const HomeDebtorsSection({super.key, required this.debtors});

  Future<void> _addPerson(BuildContext context) async {
    final bloc = context.read<HomeDebtorsBloc>();
    final person = await NewPersonSheetContainer.show(context);
    if (person != null) bloc.add(HomeDebtorAdded(debtor: person));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text('Devedores', style: OweMeTextStyles.headline2),
            ),
            IconButton(
              icon: const Icon(Icons.add, size: 24),
              tooltip: 'Adicionar pessoa',
              onPressed: () => _addPerson(context),
            ),
          ],
        ),
        const SizedBox(height: 8),
        DebtorsList(debtors: debtors),
      ],
    );
  }
}
