import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/presentation/blocs/recurring_records/recurring_records_bloc.dart';
import 'package:owe_me/src/presentation/pages/recurring_records/recurring_records_page.dart';

/// Provides the bloc of a person's "Repetições" and loads them. Open it with
/// [open].
class RecurringRecordsContainer extends StatelessWidget {
  final Debtor debtor;

  const RecurringRecordsContainer({super.key, required this.debtor});

  /// Opens [debtor]'s "Repetições"; completes when the user goes back.
  static Future<void> open(BuildContext context, {required Debtor debtor}) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RecurringRecordsContainer(debtor: debtor),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          GetIt.instance<RecurringRecordsBloc>(param1: debtor)
            ..add(const RecurringRecordsLoadRequested()),
      child: const RecurringRecordsPage(),
    );
  }
}
