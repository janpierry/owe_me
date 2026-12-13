import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/presentation/blocs/edit_person/edit_person_bloc.dart';
import 'package:owe_me/src/presentation/models/edit_person_result.dart';
import 'package:owe_me/src/presentation/widgets/person_sheets/edit_person_sheet.dart';

/// Provides an [EditPersonBloc], started with [person], to the "Editar
/// pessoa" sheet.
class EditPersonSheetContainer extends StatelessWidget {
  final Debtor person;

  const EditPersonSheetContainer({super.key, required this.person});

  /// Opens the "Editar pessoa" sheet for [person]. Completes with what
  /// changed, or null when nothing did.
  static Future<EditPersonResult?> show(
    BuildContext context, {
    required Debtor person,
  }) {
    return showModalBottomSheet<EditPersonResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => EditPersonSheetContainer(person: person),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          GetIt.instance<EditPersonBloc>()..add(EditPersonStarted(person)),
      child: EditPersonSheet(person: person),
    );
  }
}
