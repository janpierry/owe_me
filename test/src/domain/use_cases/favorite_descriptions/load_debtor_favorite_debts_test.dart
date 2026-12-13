import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:owe_me/src/core/error/failures/failures.dart';
import 'package:owe_me/src/core/presentation/extensions/dartz_extensions.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/entities/favorite_description.dart';
import 'package:owe_me/src/domain/enums/owe_type.dart';
import 'package:owe_me/src/domain/repositories/favorite_description_repository.dart';
import 'package:owe_me/src/domain/use_cases/favorite_descriptions/load_debtor_favorite_debts.dart';

class MockFavoriteDescriptionRepository extends Mock
    implements FavoriteDescriptionRepository {}

void main() {
  late MockFavoriteDescriptionRepository repository;
  late LoadDebtorFavoriteDebts loadDebtorFavoriteDebts;

  final ana = Debtor.create(id: 1, nickname: 'Ana Paula').asRight();

  setUp(() {
    repository = MockFavoriteDescriptionRepository();
    loadDebtorFavoriteDebts = LoadDebtorFavoriteDebts(repository: repository);
  });

  test('returns the person\'s favorite debts in the repository\'s usage '
      'order', () async {
    final mostUsedFirst = [
      for (final (id, description) in [(3, 'Pizza'), (1, 'Almoço')])
        FavoriteDescription.create(
          id: id,
          description: description,
          favoriteType: OweType.debt,
        ).asRight(),
    ];
    when(() => repository.loadDebtorFavoriteDebts(ana))
        .thenAnswer((_) async => Right(mostUsedFirst));

    final result = await loadDebtorFavoriteDebts(ana);

    expect(result.asRight(), mostUsedFirst);
    verify(() => repository.loadDebtorFavoriteDebts(ana)).called(1);
    verifyNoMoreInteractions(repository);
  });

  test('passes on the repository\'s failure', () async {
    const failure = DefaultFailure('Failed to load');
    when(() => repository.loadDebtorFavoriteDebts(ana))
        .thenAnswer((_) async => const Left(failure));

    final result = await loadDebtorFavoriteDebts(ana);

    expect(result, const Left(failure));
  });
}
