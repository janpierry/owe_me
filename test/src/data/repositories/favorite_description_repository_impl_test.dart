import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:owe_me/src/core/error/failures/failures.dart';
import 'package:owe_me/src/core/presentation/extensions/dartz_extensions.dart';
import 'package:owe_me/src/data/data_sources/favorite_description_data_source.dart';
import 'package:owe_me/src/data/models/favorite_description_model.dart';
import 'package:owe_me/src/data/repositories/favorite_description_repository_impl.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/entities/favorite_description.dart';
import 'package:owe_me/src/domain/enums/owe_type.dart';

class MockFavoriteDescriptionDataSource extends Mock
    implements FavoriteDescriptionDataSource {}

FavoriteDescription favorite(
  int? id,
  String description, {
  OweType type = OweType.debt,
}) {
  return FavoriteDescription.create(
    id: id,
    description: description,
    favoriteType: type,
  ).asRight();
}

void main() {
  late MockFavoriteDescriptionDataSource dataSource;
  late FavoriteDescriptionRepositoryImpl repository;

  final ana = Debtor.create(id: 1, nickname: 'Ana Paula').asRight();
  final unsavedDebtor = Debtor.create(nickname: 'Bia').asRight();

  setUpAll(() {
    registerFallbackValue(
      const FavoriteDescriptionModel(
        id: null,
        debtorId: 0,
        description: '',
        favoriteType: 'debt',
      ),
    );
  });

  setUp(() {
    dataSource = MockFavoriteDescriptionDataSource();
    repository = FavoriteDescriptionRepositoryImpl(
      favoriteDescriptionDataSource: dataSource,
    );
  });

  group('addFavoriteDescription', () {
    test('saves it for the person and returns it with the new id', () async {
      when(() => dataSource.insertFavoriteDescription(any()))
          .thenAnswer((_) async => 12);

      final result = await repository.addFavoriteDescription(
        favorite(null, 'Almoço'),
        ana,
      );

      expect(result.asRight(), favorite(12, 'Almoço'));
      final inserted =
          verify(() => dataSource.insertFavoriteDescription(captureAny()))
                  .captured
                  .single
              as FavoriteDescriptionModel;
      expect(
        inserted,
        const FavoriteDescriptionModel(
          id: null,
          debtorId: 1,
          description: 'Almoço',
          favoriteType: 'debt',
        ),
      );
    });

    test('fails for a person not saved yet', () async {
      final result = await repository.addFavoriteDescription(
        favorite(null, 'Almoço'),
        unsavedDebtor,
      );

      expect(result.asLeft(), isA<DebtorIdNotFoundFailure>());
      verifyNever(() => dataSource.insertFavoriteDescription(any()));
    });

    test('turns a failed insert into a failure', () async {
      when(() => dataSource.insertFavoriteDescription(any()))
          .thenThrow(Exception('disk full'));

      final result = await repository.addFavoriteDescription(
        favorite(null, 'Almoço'),
        ana,
      );

      expect(result.asLeft(), isA<DefaultFailure>());
    });
  });

  group('removeFavoriteDescription', () {
    test('deletes it by id', () async {
      when(() => dataSource.deleteFavoriteDescription(any()))
          .thenAnswer((_) async {});

      final result = await repository.removeFavoriteDescription(
        favorite(7, 'Almoço'),
      );

      expect(result.isRight(), isTrue);
      verify(() => dataSource.deleteFavoriteDescription(7)).called(1);
    });

    test('fails for a favorite that was never saved', () async {
      final result = await repository.removeFavoriteDescription(
        favorite(null, 'Almoço'),
      );

      expect(result.isLeft(), isTrue);
      verifyNever(() => dataSource.deleteFavoriteDescription(any()));
    });

    test('turns a failed delete into a failure', () async {
      when(() => dataSource.deleteFavoriteDescription(any()))
          .thenThrow(Exception('locked'));

      final result = await repository.removeFavoriteDescription(
        favorite(7, 'Almoço'),
      );

      expect(result.asLeft(), isA<DefaultFailure>());
    });
  });

  group('loading', () {
    test('keeps the data source\'s order of debts, most used first', () async {
      when(() => dataSource.queryFavoriteDebtsByDebtorId(1)).thenAnswer(
        (_) async => const [
          FavoriteDescriptionModel(
            id: 3,
            debtorId: 1,
            description: 'Pizza',
            favoriteType: 'debt',
          ),
          FavoriteDescriptionModel(
            id: 1,
            debtorId: 1,
            description: 'Almoço',
            favoriteType: 'debt',
          ),
        ],
      );

      final result = await repository.loadDebtorFavoriteDebts(ana);

      expect(result.asRight(), [favorite(3, 'Pizza'), favorite(1, 'Almoço')]);
    });

    test(
      'keeps the data source\'s order of credits, most used first',
      () async {
        when(() => dataSource.queryFavoriteCreditsByDebtorId(1)).thenAnswer(
          (_) async => const [
            FavoriteDescriptionModel(
              id: 5,
              debtorId: 1,
              description: 'Ingresso',
              favoriteType: 'credit',
            ),
            FavoriteDescriptionModel(
              id: 2,
              debtorId: 1,
              description: 'Empréstimo',
              favoriteType: 'credit',
            ),
          ],
        );

        final result = await repository.loadDebtorFavoriteCredits(ana);

        expect(result.asRight(), [
          favorite(5, 'Ingresso', type: OweType.credit),
          favorite(2, 'Empréstimo', type: OweType.credit),
        ]);
      },
    );

    test('fails for a person not saved yet', () async {
      final result = await repository.loadDebtorFavoriteDebts(unsavedDebtor);

      expect(result.asLeft(), isA<DebtorIdNotFoundFailure>());
    });
  });
}
