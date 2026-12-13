import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:owe_me/src/core/error/failures/failures.dart';
import 'package:owe_me/src/core/presentation/extensions/dartz_extensions.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/use_cases/debtor/add_debtor.dart';
import 'package:owe_me/src/domain/use_cases/debtor/load_debtors.dart';
import 'package:owe_me/src/domain/validation/failures/amount_validation_failures.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';
import 'package:owe_me/src/presentation/blocs/record_flow/value_step/record_value_step_bloc.dart';
import 'package:owe_me/src/presentation/models/enums/form_status.dart';
import 'package:owe_me/src/presentation/models/enums/record_kind.dart';
import 'package:owe_me/src/presentation/models/record_flow/record_value_step_setup.dart';

class MockLoadDebtors extends Mock implements LoadDebtors {}

class MockAddDebtor extends Mock implements AddDebtor {}

class FakeDebtor extends Fake implements Debtor {}

void main() {
  const amount = Money(cents: 3200);
  final ana = Debtor.create(
    id: 1,
    nickname: 'Ana Paula',
    totalDebt: const Money(cents: 9500),
  ).asRight();
  final carlos = Debtor.create(id: 2, nickname: 'Tio Carlos').asRight();
  final bia = Debtor.create(id: 3, nickname: 'Bia').asRight();

  late MockLoadDebtors loadDebtors;
  late MockAddDebtor addDebtor;
  late RecordValueStepBloc bloc;
  late List<RecordValueStepState> states;
  late StreamSubscription<RecordValueStepState> statesSubscription;

  setUpAll(() => registerFallbackValue(FakeDebtor()));

  setUp(() {
    loadDebtors = MockLoadDebtors();
    addDebtor = MockAddDebtor();
    when(() => loadDebtors()).thenAnswer((_) async => Right([ana, carlos]));
  });

  tearDown(() async {
    await statesSubscription.cancel();
    await bloc.close();
  });

  /// Opens the step as the container does: builds the bloc from [setup] and
  /// asks for the people.
  Future<void> openStep([
    RecordValueStepSetup setup = const RecordValueStepSetup(),
  ]) async {
    bloc = RecordValueStepBloc(
      setup: setup,
      loadDebtors: loadDebtors,
      addDebtor: addDebtor,
    );
    states = [];
    statesSubscription = bloc.stream.listen(states.add);
    bloc.add(const RecordValueStepLoadDebtorsRequested());
    await pumpEventQueue();
  }

  Future<void> send(RecordValueStepEvent event) async {
    bloc.add(event);
    await pumpEventQueue();
  }

  group('opening', () {
    test('starts on "Me deve", at zero, with no error shown', () async {
      await openStep();

      expect(bloc.state.kind, RecordKind.theyOweMe);
      expect(bloc.state.amount.value, Money.zero);
      expect(bloc.state.amount.isValid, isFalse);
      expect(bloc.state.amount.showError, isFalse);
      expect(bloc.state.showDebtorError, isFalse);
    });

    test('starts with the kind, person and amount it was given', () async {
      await openStep(
        RecordValueStepSetup(
          kind: RecordKind.iOweThem,
          debtor: carlos,
          amount: amount,
        ),
      );

      expect(bloc.state.kind, RecordKind.iOweThem);
      expect(bloc.state.selectedDebtor, carlos);
      expect(bloc.state.amount.value, amount);
      expect(bloc.state.amount.isValid, isTrue);
    });

    test(
      'loads the people, with nobody chosen when there are several',
      () async {
        await openStep();

        expect(bloc.state.debtorsStatus, FormStatus.success);
        expect(bloc.state.debtors, [ana, carlos]);
        expect(bloc.state.selectedDebtor, isNull);
      },
    );

    test('chooses the only person when there is just one', () async {
      when(() => loadDebtors()).thenAnswer((_) async => Right([bia]));

      await openStep();

      expect(bloc.state.selectedDebtor, bia);
    });

    test('keeps the person it started with, among several', () async {
      await openStep(RecordValueStepSetup(debtor: carlos));

      expect(bloc.state.selectedDebtor, carlos);
    });

    test(
      'takes the loaded copy of the person it started with, so the balance is '
      'current',
      () async {
        final staleAna = ana.copyWith(totalDebt: Money.zero).asRight();

        await openStep(RecordValueStepSetup(debtor: staleAna));

        expect(bloc.state.selectedDebtor, ana);
      },
    );

    test('reports a failed load', () async {
      when(() => loadDebtors()).thenAnswer((_) async => Left(DefaultFailure()));

      await openStep();

      expect(bloc.state.debtorsStatus, FormStatus.error);
      expect(bloc.state.debtors, isEmpty);
    });

    test(
      'editing a saved record shows only its person, without loading',
      () async {
        await openStep(
          RecordValueStepSetup(
            mode: RecordValueStepMode.edit,
            debtor: ana,
            amount: amount,
          ),
        );

        verifyNever(() => loadDebtors());
        expect(bloc.state.debtors, [ana]);
        expect(bloc.state.selectedDebtor, ana);
      },
    );
  });

  group('switching the kind', () {
    test('changes the kind and keeps the amount and the person', () async {
      await openStep(RecordValueStepSetup(debtor: ana, amount: amount));

      for (final kind in [RecordKind.iOweThem, RecordKind.theyPaidMe]) {
        await send(RecordValueStepKindChanged(kind: kind));

        expect(bloc.state.kind, kind);
        expect(bloc.state.amount.value, amount);
        expect(bloc.state.selectedDebtor, ana);
      }
    });

    test('from a review, stays within debts: "Eu devo" is allowed, "Me pagou" '
        'is not', () async {
      await openStep(
        RecordValueStepSetup(
          mode: RecordValueStepMode.review,
          debtor: ana,
          amount: amount,
        ),
      );

      await send(const RecordValueStepKindChanged(kind: RecordKind.theyPaidMe));
      expect(bloc.state.kind, RecordKind.theyOweMe);

      await send(const RecordValueStepKindChanged(kind: RecordKind.iOweThem));
      expect(bloc.state.kind, RecordKind.iOweThem);
    });

    test('from a payment review, stays a payment', () async {
      await openStep(
        RecordValueStepSetup(
          mode: RecordValueStepMode.review,
          kind: RecordKind.theyPaidMe,
          debtor: ana,
          amount: amount,
        ),
      );

      await send(const RecordValueStepKindChanged(kind: RecordKind.theyOweMe));

      expect(bloc.state.kind, RecordKind.theyPaidMe);
    });
  });

  group('the amount', () {
    test('validates each change without showing the error yet', () async {
      await openStep();

      await send(const RecordValueStepAmountChanged(amount: amount));
      expect(bloc.state.amount.value, amount);
      expect(bloc.state.amount.isValid, isTrue);

      await send(const RecordValueStepAmountChanged(amount: Money.zero));
      expect(bloc.state.amount.failure, isA<AmountZeroOrLessFailure>());
      expect(bloc.state.amount.showError, isFalse);
    });

    test('rejects an amount over the limit', () async {
      await openStep();

      await send(
        RecordValueStepAmountChanged(amount: Money(cents: Money.max.cents + 1)),
      );

      expect(bloc.state.amount.failure, isA<AmountExceedsLimitFailure>());
    });

    test('after the first "Continuar", shows and clears the error as the user '
        'types', () async {
      await openStep(RecordValueStepSetup(debtor: ana));

      await send(const RecordValueStepContinueRequested());
      expect(bloc.state.amount.showError, isTrue);

      await send(const RecordValueStepAmountChanged(amount: amount));
      expect(bloc.state.amount.showError, isFalse);

      await send(const RecordValueStepAmountChanged(amount: Money.zero));
      expect(bloc.state.amount.showError, isTrue);
    });
  });

  group('choosing a person', () {
    test('selects the tapped person', () async {
      await openStep();

      await send(RecordValueStepDebtorSelected(debtor: carlos));

      expect(bloc.state.selectedDebtor, carlos);
    });

    test('is ignored while editing a saved record', () async {
      await openStep(
        RecordValueStepSetup(mode: RecordValueStepMode.edit, debtor: ana),
      );

      await send(RecordValueStepDebtorSelected(debtor: carlos));

      expect(bloc.state.selectedDebtor, ana);
    });
  });

  group('adding a person', () {
    test('saves them, reloads the people and selects the new one', () async {
      when(() => addDebtor(debtor: any(named: 'debtor')))
          .thenAnswer((_) async => Right(bia));
      await openStep();
      when(() => loadDebtors())
          .thenAnswer((_) async => Right([ana, carlos, bia]));

      await send(const RecordValueStepAddDebtorRequested(nickname: 'Bia'));

      final saved =
          verify(() => addDebtor(debtor: captureAny(named: 'debtor')))
                  .captured
                  .single
              as Debtor;
      expect(saved.nickname, 'Bia');
      expect(saved.id, isNull);
      expect(bloc.state.debtors, [ana, carlos, bia]);
      expect(bloc.state.selectedDebtor, bia);
    });

    test('reports a failed save and keeps the selection', () async {
      when(() => addDebtor(debtor: any(named: 'debtor')))
          .thenAnswer((_) async => Left(DefaultFailure()));
      await openStep(RecordValueStepSetup(debtor: ana));

      await send(const RecordValueStepAddDebtorRequested(nickname: 'Bia'));

      expect(
        states.map((state) => state.addDebtorStatus),
        contains(FormStatus.error),
      );
      expect(bloc.state.addDebtorStatus, FormStatus.initial);
      expect(bloc.state.selectedDebtor, ana);
    });
  });

  group('"Continuar"', () {
    test('fails without a person and shows the person error', () async {
      await openStep(const RecordValueStepSetup(amount: amount));

      await send(const RecordValueStepContinueRequested());

      expect(
        states.map((state) => state.status),
        isNot(contains(FormStatus.success)),
      );
      expect(states.map((state) => state.status), contains(FormStatus.error));
      expect(bloc.state.showDebtorError, isTrue);
      expect(bloc.state.amount.showError, isFalse);
    });

    test('fails with a zero amount and shows the amount error', () async {
      await openStep(RecordValueStepSetup(debtor: ana));

      await send(const RecordValueStepContinueRequested());

      expect(states.map((state) => state.status), contains(FormStatus.error));
      expect(bloc.state.amount.showError, isTrue);
      expect(bloc.state.showDebtorError, isFalse);
    });

    test('hides the person error once someone is chosen', () async {
      await openStep(const RecordValueStepSetup(amount: amount));
      await send(const RecordValueStepContinueRequested());

      await send(RecordValueStepDebtorSelected(debtor: carlos));

      expect(bloc.state.showDebtorError, isFalse);
    });

    test('succeeds with every field valid and hands them on', () async {
      await openStep(
        RecordValueStepSetup(
          kind: RecordKind.theyPaidMe,
          debtor: ana,
          amount: amount,
        ),
      );

      await send(const RecordValueStepContinueRequested());

      final success = states.singleWhere(
        (state) => state.status == FormStatus.success,
      );
      expect(
        success.result,
        RecordValueStepResult(
          kind: RecordKind.theyPaidMe,
          debtor: ana,
          amount: amount,
        ),
      );
      expect(bloc.state.status, FormStatus.initial);
    });
  });
}
