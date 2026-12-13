import 'package:get_it/get_it.dart';
import 'package:owe_me/src/data/data_sources/debtor_data_source.dart';
import 'package:owe_me/src/data/repositories/debtor_repository_impl.dart';
import 'package:owe_me/src/domain/repositories/debtor_repository.dart';
import 'package:owe_me/src/domain/use_cases/debtor/add_debtor.dart';
import 'package:owe_me/src/domain/use_cases/debtor/edit_debtor.dart';
import 'package:owe_me/src/domain/use_cases/debtor/load_debtors.dart';
import 'package:owe_me/src/domain/use_cases/debtor/remove_debtor.dart';
import 'package:owe_me/src/presentation/blocs/debtor/debtor_bloc.dart';
import 'package:owe_me/src/presentation/blocs/edit_person/edit_person_bloc.dart';
import 'package:owe_me/src/presentation/blocs/home_debtors/home_debtors_bloc.dart';
import 'package:owe_me/src/presentation/blocs/new_person/new_person_bloc.dart';

void initDebtorInjections() {
  final inj = GetIt.instance;

  //Blocs
  inj
    ..registerFactory<HomeDebtorsBloc>(
      () => HomeDebtorsBloc(
        loadDebtors: inj(),
        removeMonetaryRecordAndUpdateDebtor: inj(),
      ),
    )
    ..registerFactory<DebtorBloc>(
      () => DebtorBloc(
        loadDebtors: inj(),
        loadDebtorMonetaryRecordHistory: inj(),
        loadDebtorRecurringOweRecords: inj(),
        addMonetaryRecordAndUpdateDebtor: inj(),
        editMonetaryRecordAndUpdateDebtor: inj(),
        removeMonetaryRecordAndUpdateDebtor: inj(),
      ),
    )
    ..registerFactory<NewPersonBloc>(
      () => NewPersonBloc(addDebtor: inj(), loadDebtors: inj()),
    )
    ..registerFactory<EditPersonBloc>(
      () => EditPersonBloc(
        editDebtor: inj(),
        removeDebtor: inj(),
        loadDebtors: inj(),
        loadDebtorMonetaryRecordHistory: inj(),
        loadDebtorRecurringOweRecords: inj(),
      ),
    );

  //Use Cases
  inj
    ..registerLazySingleton<LoadDebtors>(() => LoadDebtors(repository: inj()))
    ..registerLazySingleton<AddDebtor>(() => AddDebtor(repository: inj()))
    ..registerLazySingleton<EditDebtor>(() => EditDebtor(repository: inj()))
    ..registerLazySingleton<RemoveDebtor>(
      () => RemoveDebtor(repository: inj()),
    );

  //Repositories
  inj.registerLazySingleton<DebtorRepository>(
    () => DebtorRepositoryImpl(debtorDataSource: inj()),
  );

  //Data Sources
  inj.registerLazySingleton<DebtorDataSource>(
    () => DebtorDataSourceImpl(oweMeDatabase: inj()),
  );
}
