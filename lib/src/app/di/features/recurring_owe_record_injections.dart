import 'package:get_it/get_it.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/entities/recurring_owe_record.dart';
import 'package:owe_me/src/data/data_sources/recurring_owe_record_data_source.dart';
import 'package:owe_me/src/data/repositories/recurring_owe_record_repository_impl.dart';
import 'package:owe_me/src/domain/repositories/recurring_owe_record_repository.dart';
import 'package:owe_me/src/domain/use_cases/recurring_owe_record/add_recurring_owe_record.dart';
import 'package:owe_me/src/domain/use_cases/recurring_owe_record/edit_recurring_owe_record.dart';
import 'package:owe_me/src/domain/use_cases/recurring_owe_record/end_recurring_owe_record.dart';
import 'package:owe_me/src/domain/use_cases/recurring_owe_record/generate_due_recurring_records.dart';
import 'package:owe_me/src/domain/use_cases/recurring_owe_record/load_debtor_recurring_owe_records.dart';
import 'package:owe_me/src/presentation/blocs/edit_recurring_record/edit_recurring_record_bloc.dart';
import 'package:owe_me/src/presentation/blocs/recurring_records/recurring_records_bloc.dart';
import 'package:owe_me/src/presentation/notifiers/generated_records_notifier.dart';

void initRecurringOweRecordInjections() {
  final inj = GetIt.instance;

  // The scheduler reports each generation run here; the open screens listen.
  inj.registerLazySingleton<GeneratedRecordsNotifier>(
    GeneratedRecordsNotifier.new,
    dispose: (notifier) => notifier.dispose(),
  );

  //Blocs
  inj
    // A person's "Repetições": `inj<RecurringRecordsBloc>(param1: debtor)`.
    ..registerFactoryParam<RecurringRecordsBloc, Debtor, void>(
      (debtor, _) => RecurringRecordsBloc(
        debtor: debtor,
        loadDebtorRecurringOweRecords: inj(),
      ),
    )
    // "Editar repetição": `inj<EditRecurringRecordBloc>(param1: recurrence)`.
    ..registerFactoryParam<EditRecurringRecordBloc, RecurringOweRecord, void>(
      (recurrence, _) => EditRecurringRecordBloc(
        recurrence: recurrence,
        editRecurringOweRecord: inj(),
        endRecurringOweRecord: inj(),
      ),
    );

  //Use Cases
  inj
    ..registerLazySingleton<AddRecurringOweRecord>(
      () => AddRecurringOweRecord(repository: inj()),
    )
    ..registerLazySingleton<EditRecurringOweRecord>(
      () => EditRecurringOweRecord(repository: inj()),
    )
    ..registerLazySingleton<EndRecurringOweRecord>(
      () => EndRecurringOweRecord(repository: inj()),
    )
    ..registerLazySingleton<LoadDebtorRecurringOweRecords>(
      () => LoadDebtorRecurringOweRecords(repository: inj()),
    )
    ..registerLazySingleton<GenerateDueRecurringRecords>(
      () => GenerateDueRecurringRecords(repository: inj()),
    );

  //Repositories
  inj.registerLazySingleton<RecurringOweRecordRepository>(
    () => RecurringOweRecordRepositoryImpl(recurringOweRecordDataSource: inj()),
  );

  //Data Sources
  inj.registerLazySingleton<RecurringOweRecordDataSource>(
    () => RecurringOweRecordDataSourceImpl(oweMeDatabase: inj()),
  );
}
