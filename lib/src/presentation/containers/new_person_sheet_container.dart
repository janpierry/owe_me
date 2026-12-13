import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/presentation/blocs/new_person/new_person_bloc.dart';
import 'package:owe_me/src/presentation/widgets/person_sheets/new_person_sheet.dart';

/// Provides a [NewPersonBloc] to the "Nova pessoa" sheet.
class NewPersonSheetContainer extends StatelessWidget {
  const NewPersonSheetContainer({super.key});

  /// Opens the "Nova pessoa" sheet. Completes with the saved person, or null
  /// when the sheet closes without saving, including through
  /// `Abrir <apelido>`, which opens that person's page instead.
  static Future<Debtor?> show(BuildContext context) {
    return showModalBottomSheet<Debtor>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const NewPersonSheetContainer(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => GetIt.instance<NewPersonBloc>(),
      child: const NewPersonSheet(),
    );
  }
}
