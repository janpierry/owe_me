import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:owe_me/src/core/error/failures/failures.dart';
import 'package:owe_me/src/core/presentation/extensions/dartz_extensions.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/entities/favorite_description.dart';
import 'package:owe_me/src/domain/enums/owe_type.dart';
import 'package:owe_me/src/domain/use_cases/favorite_descriptions/add_favorite_description.dart';
import 'package:owe_me/src/domain/use_cases/favorite_descriptions/load_debtor_favorite_credits.dart';
import 'package:owe_me/src/domain/use_cases/favorite_descriptions/load_debtor_favorite_debts.dart';
import 'package:owe_me/src/domain/use_cases/favorite_descriptions/remove_favorite_description.dart';
import 'package:owe_me/src/domain/validation/failures/description_validation_failures.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';
import 'package:owe_me/src/presentation/blocs/record_flow/description_step/record_description_step_bloc.dart';
import 'package:owe_me/src/presentation/models/drafts/record_draft.dart';
import 'package:owe_me/src/presentation/models/enums/form_status.dart';
import 'package:owe_me/src/presentation/models/record_flow/favorite_change.dart';
import 'package:owe_me/src/presentation/models/record_flow/record_description_step_setup.dart';

class MockLoadDebtorFavoriteDebts extends Mock
    implements LoadDebtorFavoriteDebts {}

class MockLoadDebtorFavoriteCredits extends Mock
    implements LoadDebtorFavoriteCredits {}

class MockAddFavoriteDescription extends Mock
    implements AddFavoriteDescription {}

class MockRemoveFavoriteDescription extends Mock
    implements RemoveFavoriteDescription {}

class FakeDebtor extends Fake implements Debtor {}

class FakeFavoriteDescription extends Fake implements FavoriteDescription {}

class FakeAddFavoriteDescriptionParams extends Fake
    implements AddFavoriteDescriptionParams {}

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
  const amount = Money(cents: 3200);
  final ana = Debtor.create(id: 1, nickname: 'Ana Paula').asRight();

  // Most used first, as the repository returns them.
  final pizza = favorite(2, 'Pizza de sexta');
  final almoco = favorite(1, 'Almoço');
  final cinema = favorite(3, 'Cinema');
  final acai = favorite(4, 'Açaí');
  final presenteDaBia = favorite(5, 'Presente da Bia');
  final vaquinha = favorite(6, 'Vaquinha do presente');
  final allFavorites = [pizza, almoco, cinema, acai, presenteDaBia, vaquinha];

  late MockLoadDebtorFavoriteDebts loadFavoriteDebts;
  late MockLoadDebtorFavoriteCredits loadFavoriteCredits;
  late MockAddFavoriteDescription addFavorite;
  late MockRemoveFavoriteDescription removeFavorite;
  late RecordDescriptionStepBloc bloc;
  late List<RecordDescriptionStepState> states;
  late StreamSubscription<RecordDescriptionStepState> statesSubscription;

  setUpAll(() {
    registerFallbackValue(FakeDebtor());
    registerFallbackValue(FakeFavoriteDescription());
    registerFallbackValue(FakeAddFavoriteDescriptionParams());
  });

  setUp(() {
    loadFavoriteDebts = MockLoadDebtorFavoriteDebts();
    loadFavoriteCredits = MockLoadDebtorFavoriteCredits();
    addFavorite = MockAddFavoriteDescription();
    removeFavorite = MockRemoveFavoriteDescription();
    when(() => loadFavoriteDebts(any()))
        .thenAnswer((_) async => Right(allFavorites));
    when(() => removeFavorite(any()))
        .thenAnswer((_) async => const Right(null));
  });

  tearDown(() async {
    await statesSubscription.cancel();
    await bloc.close();
  });

  OweRecordDraft draftWith({
    String? description,
    OweType oweType = OweType.debt,
  }) {
    return OweRecordDraft(
      oweType: oweType,
      amount: amount,
      description: description,
    );
  }

  /// Opens the step as the container does: builds the bloc from a setup and
  /// asks for the favorites.
  Future<void> openStep({OweRecordDraft? draft}) async {
    bloc = RecordDescriptionStepBloc(
      setup: RecordDescriptionStepSetup(
        debtor: ana,
        draft: draft ?? draftWith(),
      ),
      loadDebtorFavoriteDebts: loadFavoriteDebts,
      loadDebtorFavoriteCredits: loadFavoriteCredits,
      addFavoriteDescription: addFavorite,
      removeFavoriteDescription: removeFavorite,
    );
    states = [];
    statesSubscription = bloc.stream.listen(states.add);
    bloc.add(const RecordDescriptionStepFavoritesRequested());
    await pumpEventQueue();
  }

  Future<void> send(RecordDescriptionStepEvent event) async {
    bloc.add(event);
    await pumpEventQueue();
  }

  Future<void> type(String text) =>
      send(RecordDescriptionStepDescriptionChanged(description: text));

  Iterable<FavoriteChange> announcedChanges() =>
      states.map((state) => state.favoriteChange).nonNulls;

  /// Saving [description] answers with [saved].
  void stubSave(String description, FavoriteDescription saved) {
    when(
      () => addFavorite(
        any(
          that: isA<AddFavoriteDescriptionParams>().having(
            (params) => params.favoriteDescription.description,
            'description',
            description,
          ),
        ),
      ),
    ).thenAnswer((_) async => Right(saved));
  }

  group('opening', () {
    test('loads the person\'s favorite debts, most used first', () async {
      await openStep();

      verify(() => loadFavoriteDebts(ana)).called(1);
      verifyNever(() => loadFavoriteCredits(any()));
      expect(bloc.state.favoritesStatus, FormStatus.success);
      expect(bloc.state.favorites, allFavorites);
      expect(bloc.state.visibleFavorites, allFavorites);
    });

    test('loads the favorite credits for "Eu devo"', () async {
      final lent = favorite(7, 'Empréstimo', type: OweType.credit);
      when(() => loadFavoriteCredits(any()))
          .thenAnswer((_) async => Right([lent]));

      await openStep(draft: draftWith(oweType: OweType.credit));

      verify(() => loadFavoriteCredits(ana)).called(1);
      verifyNever(() => loadFavoriteDebts(any()));
      expect(bloc.state.favorites, [lent]);
    });

    test('starts with the draft\'s description, its chip selected', () async {
      await openStep(draft: draftWith(description: 'Almoço'));

      expect(bloc.state.description.value, 'Almoço');
      expect(bloc.state.isSelected(almoco), isTrue);
      expect(bloc.state.isFavorite, isTrue);
    });

    test('reports a failed load', () async {
      when(() => loadFavoriteDebts(any()))
          .thenAnswer((_) async => const Left(DefaultFailure()));

      await openStep();

      expect(bloc.state.favoritesStatus, FormStatus.error);
      expect(bloc.state.favorites, isEmpty);
    });
  });

  group('typing', () {
    test('filters the favorites, ignoring accents', () async {
      await openStep();

      await type('acai');

      expect(bloc.state.isFiltering, isTrue);
      expect(bloc.state.visibleFavorites, [acai]);
    });

    test('filters ignoring case, keeping the usage order', () async {
      await openStep();

      await type('PRESENTE');

      expect(bloc.state.visibleFavorites, [presenteDaBia, vaquinha]);
    });

    test('with no match, leaves no favorites to show', () async {
      await openStep();

      await type('Gasolina');

      expect(bloc.state.visibleFavorites, isEmpty);
      expect(bloc.state.isFavorite, isFalse);
    });

    test('clearing the field shows every favorite again', () async {
      await openStep();
      await type('pizza');

      await type('');

      expect(bloc.state.isFiltering, isFalse);
      expect(bloc.state.visibleFavorites, allFavorites);
    });

    test('selects the favorite equal to the text, ignoring case and accents, '
        'and fills the star', () async {
      await openStep();

      await type('almoco ');

      expect(bloc.state.isSelected(almoco), isTrue);
      expect(bloc.state.isSelected(pizza), isFalse);
      expect(bloc.state.isFavorite, isTrue);
    });
  });

  group('the length rule', () {
    test('shows the error as soon as the text passes the limit', () async {
      await openStep();

      await type('a' * 101);

      expect(
        bloc.state.description.failure,
        isA<DescriptionExceedsLimitFailure>(),
      );
      expect(bloc.state.description.showError, isTrue);
      expect(bloc.state.isStarEnabled, isFalse);

      await type('a' * 100);

      expect(bloc.state.description.isValid, isTrue);
      expect(bloc.state.description.showError, isFalse);
    });

    test('keeps "Continuar" from leaving', () async {
      await openStep();
      await type('a' * 101);

      await send(const RecordDescriptionStepContinueRequested());

      final statuses = states.map((state) => state.status);
      expect(statuses, contains(FormStatus.error));
      expect(statuses, isNot(contains(FormStatus.success)));
      expect(bloc.state.status, FormStatus.initial);
    });
  });

  group('tapping a favorite', () {
    test('makes it the description and stays on the step (#88)', () async {
      await openStep();

      await send(RecordDescriptionStepFavoriteSelected(favorite: almoco));

      expect(bloc.state.description.value, 'Almoço');
      expect(
        states.map((state) => state.status),
        everyElement(FormStatus.initial),
      );
    });

    test('takes its text exactly as stored', () async {
      final spaced = favorite(8, 'Uber ');
      when(() => loadFavoriteDebts(any()))
          .thenAnswer((_) async => Right([spaced, almoco]));
      await openStep();

      await send(RecordDescriptionStepFavoriteSelected(favorite: spaced));

      expect(bloc.state.description.value, 'Uber ');
    });

    test('replaces what was typed', () async {
      await openStep();
      await type('alm');

      await send(RecordDescriptionStepFavoriteSelected(favorite: almoco));

      expect(bloc.state.description.value, 'Almoço');
    });

    test('announces it once, for the field to take its text, then forgets '
        'it', () async {
      await openStep();

      await send(RecordDescriptionStepFavoriteSelected(favorite: almoco));

      expect(states.map((state) => state.pickedFavorite).nonNulls, [almoco]);
      expect(bloc.state.pickedFavorite, isNull);
    });

    test('filters the favorites to its text and fills the star, as typing '
        'it would', () async {
      await openStep();

      await send(
        RecordDescriptionStepFavoriteSelected(favorite: presenteDaBia),
      );

      expect(bloc.state.isFiltering, isTrue);
      expect(bloc.state.visibleFavorites, [presenteDaBia]);
      expect(bloc.state.isSelected(presenteDaBia), isTrue);
      expect(bloc.state.isFavorite, isTrue);
    });

    test('typing goes on from its text, and "Continuar" hands on the whole '
        'description', () async {
      await openStep();
      await send(RecordDescriptionStepFavoriteSelected(favorite: almoco));

      await type('Almoço com a Ana');

      expect(bloc.state.isFavorite, isFalse);
      expect(bloc.state.pickedFavorite, isNull);

      await send(const RecordDescriptionStepContinueRequested());

      final success = states.singleWhere(
        (state) => state.status == FormStatus.success,
      );
      expect(success.result.description, 'Almoço com a Ana');
      expect(success.result.amount, amount);
      expect(success.result.oweType, OweType.debt);
      expect(bloc.state.status, FormStatus.initial);
    });

    test('"Continuar" right after hands on the favorite', () async {
      await openStep();
      await send(RecordDescriptionStepFavoriteSelected(favorite: almoco));

      await send(const RecordDescriptionStepContinueRequested());

      final success = states.singleWhere(
        (state) => state.status == FormStatus.success,
      );
      expect(success.result.description, 'Almoço');
    });

    test('does nothing while editing the favorites', () async {
      await openStep();
      await send(const RecordDescriptionStepEditingChanged(isEditing: true));

      await send(RecordDescriptionStepFavoriteSelected(favorite: almoco));

      expect(
        states.map((state) => state.status),
        isNot(contains(FormStatus.success)),
      );
      expect(states.map((state) => state.pickedFavorite).nonNulls, isEmpty);
      expect(bloc.state.description.value, isEmpty);
    });
  });

  group('the star', () {
    test('is off with an empty field, and does nothing', () async {
      await openStep();
      await type('   ');

      expect(bloc.state.isStarEnabled, isFalse);
      await send(const RecordDescriptionStepStarPressed());

      verifyNever(() => addFavorite(any()));
      verifyNever(() => removeFavorite(any()));
    });

    test('saves the typed text, reloads the favorites in usage order and '
        'announces it', () async {
      final natal = favorite(9, 'Presente de Natal');
      stubSave('Presente de Natal', natal);
      await openStep();
      await type('Presente de Natal ');
      when(() => loadFavoriteDebts(any()))
          .thenAnswer((_) async => Right([...allFavorites, natal]));

      await send(const RecordDescriptionStepStarPressed());

      final params =
          verify(() => addFavorite(captureAny())).captured.single
              as AddFavoriteDescriptionParams;
      expect(params.debtor, ana);
      expect(params.favoriteDescription.description, 'Presente de Natal');
      expect(params.favoriteDescription.favoriteType, OweType.debt);
      expect(bloc.state.favorites, [...allFavorites, natal]);
      expect(announcedChanges(), [FavoriteSaved(natal)]);
      expect(bloc.state.favoriteChange, isNull);
      expect(bloc.state.isFavorite, isTrue);
    });

    test(
      'on a favorite, takes it out and announces it with its place',
      () async {
        await openStep();
        await type('Almoço');

        await send(const RecordDescriptionStepStarPressed());

        verify(() => removeFavorite(almoco)).called(1);
        expect(bloc.state.favorites, [
          pizza,
          cinema,
          acai,
          presenteDaBia,
          vaquinha,
        ]);
        expect(announcedChanges(), [FavoriteRemoved(almoco, index: 1)]);
        expect(bloc.state.isFavorite, isFalse);
      },
    );

    test('reports a failed save and keeps the favorites', () async {
      when(() => addFavorite(any()))
          .thenAnswer((_) async => const Left(DefaultFailure()));
      await openStep();
      await type('Gasolina');

      await send(const RecordDescriptionStepStarPressed());

      expect(states.map((state) => state.favoriteChangeError).nonNulls, [
        FavoriteChangeError.save,
      ]);
      expect(bloc.state.favoriteChangeError, isNull);
      expect(announcedChanges(), isEmpty);
      expect(bloc.state.favorites, allFavorites);
    });

    test('undoing a new favorite takes it out again, quietly', () async {
      final natal = favorite(9, 'Presente de Natal');
      await openStep();
      when(() => loadFavoriteDebts(any()))
          .thenAnswer((_) async => Right([...allFavorites, natal]));
      stubSave('Presente de Natal', natal);
      await type('Presente de Natal');
      await send(const RecordDescriptionStepStarPressed());
      states.clear();

      await send(
        RecordDescriptionStepUndoRequested(change: FavoriteSaved(natal)),
      );

      verify(() => removeFavorite(natal)).called(1);
      expect(bloc.state.favorites, allFavorites);
      expect(announcedChanges(), isEmpty);
    });
  });

  group('editing the favorites', () {
    test(
      '"Editar" and "Concluir" switch the mode, which shows every favorite',
      () async {
        await openStep();
        await type('acai');

        await send(const RecordDescriptionStepEditingChanged(isEditing: true));
        expect(bloc.state.isEditingFavorites, isTrue);
        expect(bloc.state.isFiltering, isFalse);
        expect(bloc.state.visibleFavorites, allFavorites);

        await send(const RecordDescriptionStepEditingChanged(isEditing: false));
        expect(bloc.state.isEditingFavorites, isFalse);
        expect(bloc.state.visibleFavorites, [acai]);
      },
    );

    test(
      'the ✕ takes the favorite out and announces it with its place',
      () async {
        await openStep();
        await send(const RecordDescriptionStepEditingChanged(isEditing: true));

        await send(RecordDescriptionStepFavoriteRemoved(favorite: cinema));

        verify(() => removeFavorite(cinema)).called(1);
        expect(bloc.state.favorites, [
          pizza,
          almoco,
          acai,
          presenteDaBia,
          vaquinha,
        ]);
        expect(announcedChanges(), [FavoriteRemoved(cinema, index: 2)]);
      },
    );

    test('undo saves a removed favorite again, back in its place', () async {
      final almocoAgain = favorite(10, 'Almoço');
      stubSave('Almoço', almocoAgain);
      await openStep();
      await send(const RecordDescriptionStepEditingChanged(isEditing: true));
      await send(RecordDescriptionStepFavoriteRemoved(favorite: almoco));
      states.clear();

      await send(
        RecordDescriptionStepUndoRequested(
          change: FavoriteRemoved(almoco, index: 1),
        ),
      );

      final params =
          verify(() => addFavorite(captureAny())).captured.single
              as AddFavoriteDescriptionParams;
      expect(params.favoriteDescription.description, 'Almoço');
      expect(params.favoriteDescription.id, isNull);
      expect(bloc.state.favorites, [
        pizza,
        almocoAgain,
        cinema,
        acai,
        presenteDaBia,
        vaquinha,
      ]);
      expect(announcedChanges(), isEmpty);
    });

    test('reports a failed removal and keeps the favorite', () async {
      when(() => removeFavorite(any()))
          .thenAnswer((_) async => const Left(DefaultFailure()));
      await openStep();
      await send(const RecordDescriptionStepEditingChanged(isEditing: true));

      await send(RecordDescriptionStepFavoriteRemoved(favorite: cinema));

      expect(states.map((state) => state.favoriteChangeError).nonNulls, [
        FavoriteChangeError.remove,
      ]);
      expect(bloc.state.favorites, allFavorites);
      expect(announcedChanges(), isEmpty);
    });
  });

  group('"Continuar"', () {
    Future<OweRecordDraft> continueStep() async {
      await send(const RecordDescriptionStepContinueRequested());
      final success = states.singleWhere(
        (state) => state.status == FormStatus.success,
      );
      expect(bloc.state.status, FormStatus.initial);
      return success.result;
    }

    test('hands on the draft with the description, trimmed', () async {
      await openStep();
      await type('  Uber da volta  ');

      final draft = await continueStep();

      expect(draft.description, 'Uber da volta');
      expect(draft.amount, amount);
      expect(draft.oweType, OweType.debt);
    });

    test('with an empty field, continues without a description', () async {
      await openStep();

      final draft = await continueStep();

      expect(draft.description, isNull);
    });

    test(
      'clearing a description chosen earlier removes it from the draft',
      () async {
        // Back from the review with "Almoço" already chosen, or editing a
        // record that had it.
        await openStep(draft: draftWith(description: 'Almoço'));
        await type('');

        final draft = await continueStep();

        expect(draft.description, isNull);
      },
    );

    test('spaces alone count as no description', () async {
      await openStep(draft: draftWith(description: 'Almoço'));
      await type('   ');

      final draft = await continueStep();

      expect(draft.description, isNull);
    });
  });
}
