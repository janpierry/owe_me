import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:owe_me/src/core/error/failures/failures.dart';
import 'package:owe_me/src/core/presentation/extensions/dartz_extensions.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/entities/favorite_description.dart';
import 'package:owe_me/src/domain/enums/owe_type.dart';
import 'package:owe_me/src/domain/failures/favorite_description_failures.dart';
import 'package:owe_me/src/domain/repositories/favorite_description_repository.dart';
import 'package:owe_me/src/domain/use_cases/favorite_descriptions/add_favorite_description.dart';

class MockFavoriteDescriptionRepository extends Mock
    implements FavoriteDescriptionRepository {}

void main() {
  late MockFavoriteDescriptionRepository repository;
  late AddFavoriteDescription addFavoriteDescription;

  final ana = Debtor.create(id: 1, nickname: 'Ana Paula').asRight();
  final unsaved = FavoriteDescription.create(
    description: 'Almoço',
    favoriteType: OweType.debt,
  ).asRight();
  final saved = FavoriteDescription.create(
    id: 7,
    description: 'Almoço',
    favoriteType: OweType.debt,
  ).asRight();
  final params = AddFavoriteDescriptionParams(
    debtor: ana,
    favoriteDescription: unsaved,
  );

  setUp(() {
    repository = MockFavoriteDescriptionRepository();
    addFavoriteDescription = AddFavoriteDescription(repository: repository);
  });

  test('saves a new favorite and returns it with its id', () async {
    when(() => repository.isDescriptionInFavorites(unsaved, ana))
        .thenAnswer((_) async => const Right(false));
    when(() => repository.addFavoriteDescription(unsaved, ana))
        .thenAnswer((_) async => Right(saved));

    final result = await addFavoriteDescription(params);

    expect(result, Right(saved));
  });

  test('refuses a description the person already has', () async {
    when(() => repository.isDescriptionInFavorites(unsaved, ana))
        .thenAnswer((_) async => const Right(true));

    final result = await addFavoriteDescription(params);

    expect(
      result.asLeft(),
      isA<FavoriteDescriptionAlreadyInFavoritesFailure>(),
    );
    verifyNever(() => repository.addFavoriteDescription(unsaved, ana));
  });

  test('passes on a failed check', () async {
    const failure = DefaultFailure('Failed to query');
    when(() => repository.isDescriptionInFavorites(unsaved, ana))
        .thenAnswer((_) async => const Left(failure));

    final result = await addFavoriteDescription(params);

    expect(result, const Left(failure));
    verifyNever(() => repository.addFavoriteDescription(unsaved, ana));
  });
}
