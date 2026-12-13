import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:owe_me/src/core/error/failures/failures.dart';
import 'package:owe_me/src/core/presentation/extensions/dartz_extensions.dart';
import 'package:owe_me/src/domain/entities/favorite_description.dart';
import 'package:owe_me/src/domain/enums/owe_type.dart';
import 'package:owe_me/src/domain/repositories/favorite_description_repository.dart';
import 'package:owe_me/src/domain/use_cases/favorite_descriptions/remove_favorite_description.dart';

class MockFavoriteDescriptionRepository extends Mock
    implements FavoriteDescriptionRepository {}

void main() {
  late MockFavoriteDescriptionRepository repository;
  late RemoveFavoriteDescription removeFavoriteDescription;

  final almoco = FavoriteDescription.create(
    id: 1,
    description: 'Almoço',
    favoriteType: OweType.debt,
  ).asRight();

  setUp(() {
    repository = MockFavoriteDescriptionRepository();
    removeFavoriteDescription = RemoveFavoriteDescription(
      repository: repository,
    );
  });

  test('removes the favorite through the repository', () async {
    when(() => repository.removeFavoriteDescription(almoco))
        .thenAnswer((_) async => const Right(null));

    final result = await removeFavoriteDescription(almoco);

    expect(result.isRight(), isTrue);
    verify(() => repository.removeFavoriteDescription(almoco)).called(1);
    verifyNoMoreInteractions(repository);
  });

  test('passes on the repository\'s failure', () async {
    const failure = DefaultFailure('Failed to delete');
    when(() => repository.removeFavoriteDescription(almoco))
        .thenAnswer((_) async => const Left(failure));

    final result = await removeFavoriteDescription(almoco);

    expect(result, const Left(failure));
  });
}
