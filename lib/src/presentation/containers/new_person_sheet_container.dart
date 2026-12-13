import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/presentation/blocs/new_person/new_person_bloc.dart';
import 'package:owe_me/src/presentation/widgets/person_sheets/new_person_sheet.dart';

/// Provides a [NewPersonBloc] to the "Nova pessoa" sheet.
class NewPersonSheetContainer extends StatelessWidget {
  final NewPersonDuplicateAction onDuplicate;

  const NewPersonSheetContainer({
    super.key,
    this.onDuplicate = NewPersonDuplicateAction.open,
  });

  /// Opens the "Nova pessoa" sheet. Completes with the saved person, or with
  /// the one who already has the nickname when [onDuplicate] is
  /// [NewPersonDuplicateAction.use]. Completes with null when the sheet
  /// closes without either, including through `Abrir <apelido>`, which opens
  /// that person's page instead.
  static Future<Debtor?> show(
    BuildContext context, {
    NewPersonDuplicateAction onDuplicate = NewPersonDuplicateAction.open,
  }) {
    return showModalBottomSheet<Debtor>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => NewPersonSheetContainer(onDuplicate: onDuplicate),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => GetIt.instance<NewPersonBloc>(),
      child: NewPersonSheet(onDuplicate: onDuplicate),
    );
  }
}
