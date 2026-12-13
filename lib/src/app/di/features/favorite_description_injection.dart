import 'package:get_it/get_it.dart';
import 'package:owe_me/src/data/data_sources/favorite_description_data_source.dart';
import 'package:owe_me/src/data/repositories/favorite_description_repository_impl.dart';
import 'package:owe_me/src/domain/repositories/favorite_description_repository.dart';
import 'package:owe_me/src/domain/use_cases/favorite_descriptions/add_favorite_description.dart';
import 'package:owe_me/src/domain/use_cases/favorite_descriptions/load_debtor_favorite_credits.dart';
import 'package:owe_me/src/domain/use_cases/favorite_descriptions/load_debtor_favorite_debts.dart';
import 'package:owe_me/src/domain/use_cases/favorite_descriptions/remove_favorite_description.dart';
import 'package:owe_me/src/presentation/blocs/record_flow/description_step/record_description_step_bloc.dart';
import 'package:owe_me/src/presentation/blocs/set_owe_record/description_step/set_owe_record_description_step_bloc.dart';
import 'package:owe_me/src/presentation/models/record_flow/record_description_step_setup.dart';

void initFavoriteDescriptionInjections() {
  final inj = GetIt.instance;

  //Blocs
  // The record flow's description step starts from the draft and person of
  // the step before, so its bloc takes them as a parameter:
  // `inj<RecordDescriptionStepBloc>(param1: …)`.
  inj.registerFactoryParam<
    RecordDescriptionStepBloc,
    RecordDescriptionStepSetup,
    void
  >(
    (setup, _) => RecordDescriptionStepBloc(
      setup: setup,
      loadDebtorFavoriteDebts: inj(),
      loadDebtorFavoriteCredits: inj(),
      addFavoriteDescription: inj(),
      removeFavoriteDescription: inj(),
    ),
  );

  inj.registerFactory<SetOweRecordDescriptionStepBloc>(
    () => SetOweRecordDescriptionStepBloc(
      addFavoriteDescription: inj(),
      loadDebtorFavoriteDebts: inj(),
      loadDebtorFavoriteCredits: inj(),
    ),
  );

  //Use Cases
  inj
    ..registerLazySingleton<AddFavoriteDescription>(
      () => AddFavoriteDescription(repository: inj()),
    )
    ..registerLazySingleton<RemoveFavoriteDescription>(
      () => RemoveFavoriteDescription(repository: inj()),
    )
    ..registerLazySingleton<LoadDebtorFavoriteCredits>(
      () => LoadDebtorFavoriteCredits(repository: inj()),
    )
    ..registerLazySingleton<LoadDebtorFavoriteDebts>(
      () => LoadDebtorFavoriteDebts(repository: inj()),
    );

  //Repositories
  inj.registerLazySingleton<FavoriteDescriptionRepository>(
    () =>
        FavoriteDescriptionRepositoryImpl(favoriteDescriptionDataSource: inj()),
  );

  //Data Sources
  inj.registerLazySingleton<FavoriteDescriptionDataSource>(
    () => FavoriteDescriptionDataSourceImpl(oweMeDatabase: inj()),
  );
}
