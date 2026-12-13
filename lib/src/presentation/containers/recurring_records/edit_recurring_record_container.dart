import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/entities/recurring_owe_record.dart';
import 'package:owe_me/src/presentation/blocs/edit_recurring_record/edit_recurring_record_bloc.dart';
import 'package:owe_me/src/presentation/models/recurrence_edit_result.dart';
import 'package:owe_me/src/presentation/pages/recurring_records/edit_recurring_record_page.dart';

/// Provides the bloc of "Editar repetição", built from the recurrence. Open
/// it with [open].
class EditRecurringRecordContainer extends StatelessWidget {
  final RecurringOweRecord recurrence;

  /// Whose recurrence it is, for the header.
  final Debtor debtor;

  const EditRecurringRecordContainer({
    super.key,
    required this.recurrence,
    required this.debtor,
  });

  /// Opens "Editar repetição" for [recurrence] (from "Repetições", or from
  /// one of its records). Completes with what happened to it, or with null
  /// when the user went back without saving.
  static Future<RecurrenceEditResult?> open(
    BuildContext context, {
    required RecurringOweRecord recurrence,
    required Debtor debtor,
  }) {
    return Navigator.of(context).push(
      MaterialPageRoute<RecurrenceEditResult>(
        builder: (_) => EditRecurringRecordContainer(
          recurrence: recurrence,
          debtor: debtor,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          GetIt.instance<EditRecurringRecordBloc>(param1: recurrence),
      child: EditRecurringRecordPage(debtor: debtor),
    );
  }
}
