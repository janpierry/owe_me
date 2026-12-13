import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:owe_me/src/core/error/failures/failures.dart';
import 'package:owe_me/src/core/presentation/extensions/dartz_extensions.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/entities/monetary_record.dart';
import 'package:owe_me/src/domain/enums/payment_method.dart';
import 'package:owe_me/src/domain/failures/debtor_failures.dart';
import 'package:owe_me/src/domain/use_cases/debtor/add_debtor.dart';
import 'package:owe_me/src/domain/use_cases/debtor/load_debtors.dart';
import 'package:owe_me/src/domain/validation/failures/amount_validation_failures.dart';
import 'package:owe_me/src/domain/validation/failures/nickname_validation_failures.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';
import 'package:owe_me/src/domain/value_objects/record_amount.dart';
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

  /// Opens the step with nobody chosen: with people, the first one is
  /// (#88), so only a failed load leaves the person empty.
  Future<void> openWithNobodyChosen([
    RecordValueStepSetup setup = const RecordValueStepSetup(),
  ]) async {
    when(() => loadDebtors()).thenAnswer((_) async => Left(DefaultFailure()));
    await openStep(setup);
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

    test('loads the people and chooses the first one, the first chip, as on '
        'Home (#88)', () async {
      await openStep();

      expect(bloc.state.debtorsStatus, FormStatus.success);
      expect(bloc.state.debtors, [ana, carlos]);
      expect(bloc.state.selectedDebtor, ana);
      expect(bloc.state.showDebtorError, isFalse);
    });

    test('follows the order the people load in', () async {
      when(() => loadDebtors())
          .thenAnswer((_) async => Right([bia, carlos, ana]));

      await openStep();

      expect(bloc.state.selectedDebtor, bia);
    });

    test('chooses the only person when there is just one', () async {
      when(() => loadDebtors()).thenAnswer((_) async => Right([bia]));

      await openStep();

      expect(bloc.state.selectedDebtor, bia);
    });

    test('keeps the person it started with, among several, rather than the '
        'first', () async {
      await openStep(RecordValueStepSetup(debtor: carlos));

      expect(bloc.state.selectedDebtor, carlos);
    });

    test(
      'keeps the person the user picked when the people load again',
      () async {
        await openStep();
        await send(RecordValueStepDebtorSelected(debtor: carlos));

        await send(const RecordValueStepLoadDebtorsRequested());

        expect(bloc.state.selectedDebtor, carlos);
      },
    );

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
      expect(bloc.state.selectedDebtor, isNull);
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
    test('selects the tapped person instead of the first', () async {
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
    test('lists the person the sheet saved and selects them', () async {
      await openStep(RecordValueStepSetup(debtor: ana));
      when(() => loadDebtors())
          .thenAnswer((_) async => Right([ana, carlos, bia]));

      await send(RecordValueStepPersonAdded(debtor: bia));

      expect(bloc.state.debtors, [ana, carlos, bia]);
      expect(bloc.state.selectedDebtor, bia);
    });

    test('adds them at the end when the people can not be reloaded', () async {
      await openStep();
      when(() => loadDebtors())
          .thenAnswer((_) async => const Left(DefaultFailure('disk error')));

      await send(RecordValueStepPersonAdded(debtor: bia));

      expect(bloc.state.debtors, [ana, carlos, bia]);
      expect(bloc.state.selectedDebtor, bia);
      expect(bloc.state.debtorsStatus, FormStatus.success);
    });

    test('is ignored while editing a saved record', () async {
      await openStep(
        RecordValueStepSetup(mode: RecordValueStepMode.edit, debtor: ana),
      );

      await send(RecordValueStepPersonAdded(debtor: bia));

      expect(bloc.state.debtors, [ana]);
      expect(bloc.state.selectedDebtor, ana);
    });
  });

  group('"Continuar"', () {
    test('fails without a person and shows the person error', () async {
      await openWithNobodyChosen(const RecordValueStepSetup(amount: amount));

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
      await openWithNobodyChosen(const RecordValueStepSetup(amount: amount));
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

  group('the first record, with no people yet (PrimeiraAnotacao)', () {
    final saved = Debtor.create(id: 7, nickname: 'Ana Paula').asRight();

    setUp(() {
      when(() => loadDebtors()).thenAnswer((_) async => const Right([]));
      when(() => addDebtor(debtor: any(named: 'debtor')))
          .thenAnswer((_) async => Right(saved));
    });

    /// Opens the step with no people, the amount and the name filled in.
    Future<void> fillIn({String name = 'Ana Paula'}) async {
      await openStep(const RecordValueStepSetup(amount: amount));
      await send(RecordValueStepNewPersonNameChanged(name: name));
    }

    test('asks for the new person\'s name when there is nobody', () async {
      await openStep();

      expect(bloc.state.isFirstRecord, isTrue);
      expect(bloc.state.selectedDebtor, isNull);
      expect(bloc.state.newPersonName.value, isEmpty);
      expect(bloc.state.newPersonName.showError, isFalse);
    });

    test('offers the chips when there are people', () async {
      when(() => loadDebtors()).thenAnswer((_) async => Right([ana]));

      await openStep();

      expect(bloc.state.isFirstRecord, isFalse);
    });

    test('a failed load is not taken for an empty list', () async {
      when(() => loadDebtors()).thenAnswer((_) async => Left(DefaultFailure()));

      await openStep();

      expect(bloc.state.isFirstRecord, isFalse);
    });

    test('validates the name with NicknameRules, showing the error only '
        'after "Continuar"', () async {
      await fillIn(name: '   ');
      expect(bloc.state.newPersonName.failure, isA<NicknameEmptyFailure>());
      expect(bloc.state.newPersonName.showError, isFalse);

      await send(const RecordValueStepContinueRequested());
      expect(bloc.state.newPersonName.showError, isTrue);
      expect(bloc.state.showDebtorError, isFalse);

      await send(const RecordValueStepNewPersonNameChanged(name: 'Ana'));
      expect(bloc.state.newPersonName.isValid, isTrue);
      expect(bloc.state.newPersonName.showError, isFalse);
    });

    test('"Continuar" with no name fails without saving anyone', () async {
      await fillIn(name: '');

      await send(const RecordValueStepContinueRequested());

      expect(states.map((state) => state.status), contains(FormStatus.error));
      verifyNever(() => addDebtor(debtor: any(named: 'debtor')));
    });

    test(
      '"Continuar" with a zero amount fails without saving anyone',
      () async {
        await openStep();
        await send(
          const RecordValueStepNewPersonNameChanged(name: 'Ana Paula'),
        );

        await send(const RecordValueStepContinueRequested());

        expect(bloc.state.amount.showError, isTrue);
        verifyNever(() => addDebtor(debtor: any(named: 'debtor')));
      },
    );

    test('"Continuar" saves the person, trimmed, and hands them on', () async {
      await fillIn(name: '  Ana Paula ');

      await send(const RecordValueStepContinueRequested());

      final added =
          verify(() => addDebtor(debtor: captureAny(named: 'debtor')))
                  .captured
                  .single
              as Debtor;
      expect(added.nickname, 'Ana Paula');
      final success = states.singleWhere(
        (state) => state.status == FormStatus.success,
      );
      expect(
        success.result,
        RecordValueStepResult(
          kind: RecordKind.theyOweMe,
          debtor: saved,
          amount: amount,
        ),
      );
      expect(bloc.state.status, FormStatus.initial);
    });

    test('back from the next step, "Continuar" goes on with the person it '
        'already saved', () async {
      await fillIn();
      await send(const RecordValueStepContinueRequested());

      await send(const RecordValueStepContinueRequested());

      verify(() => addDebtor(debtor: any(named: 'debtor'))).called(1);
      final successes = states.where(
        (state) => state.status == FormStatus.success,
      );
      expect(successes.map((state) => state.result.debtor), [saved, saved]);
    });

    test('a changed name saves another person', () async {
      final bia = Debtor.create(id: 8, nickname: 'Bia').asRight();
      await fillIn();
      await send(const RecordValueStepContinueRequested());
      when(() => addDebtor(debtor: any(named: 'debtor')))
          .thenAnswer((_) async => Right(bia));

      await send(const RecordValueStepNewPersonNameChanged(name: 'Bia'));
      await send(const RecordValueStepContinueRequested());

      verify(() => addDebtor(debtor: any(named: 'debtor'))).called(2);
      expect(
        states.lastWhere((state) => state.status == FormStatus.success).result,
        RecordValueStepResult(
          kind: RecordKind.theyOweMe,
          debtor: bia,
          amount: amount,
        ),
      );
    });

    test('a name someone already has goes on with that person', () async {
      when(() => addDebtor(debtor: any(named: 'debtor'))).thenAnswer(
        (_) async => const Left(DebtorNicknameAlreadyExistsFailure()),
      );
      await fillIn(name: 'ana paula');
      when(() => loadDebtors()).thenAnswer((_) async => Right([carlos, ana]));

      await send(const RecordValueStepContinueRequested());

      final success = states.singleWhere(
        (state) => state.status == FormStatus.success,
      );
      expect(success.result.debtor, ana);
    });

    test('a failed save shows the error and stays', () async {
      when(() => addDebtor(debtor: any(named: 'debtor')))
          .thenAnswer((_) async => Left(DefaultFailure()));
      await fillIn();

      await send(const RecordValueStepContinueRequested());

      expect(
        states.map((state) => state.status),
        isNot(contains(FormStatus.success)),
      );
      expect(bloc.state.newPersonSaveFailed, isTrue);

      await send(const RecordValueStepNewPersonNameChanged(name: 'Ana'));
      expect(bloc.state.newPersonSaveFailed, isFalse);
    });

    test('a second "Continuar" while saving is dropped', () async {
      final saving = Completer<Either<Failure, Debtor>>();
      when(() => addDebtor(debtor: any(named: 'debtor')))
          .thenAnswer((_) => saving.future);
      await fillIn();

      bloc
        ..add(const RecordValueStepContinueRequested())
        ..add(const RecordValueStepContinueRequested());
      await pumpEventQueue();
      saving.complete(Right(saved));
      await pumpEventQueue();

      verify(() => addDebtor(debtor: any(named: 'debtor'))).called(1);
      expect(
        states.where((state) => state.status == FormStatus.success),
        hasLength(1),
      );
    });
  });

  group('the "Tudo" chip of a payment', () {
    const wholeBalance = Money(cents: 9500);
    const typed = Money(cents: 8000);
    // Owes you R$ 40,00.
    final lia = Debtor.create(
      id: 4,
      nickname: 'Lia',
      totalDebt: const Money(cents: 4000),
    ).asRight();
    // You owe him R$ 80,00.
    final marcos = Debtor.create(
      id: 5,
      nickname: 'Marcos',
      totalDebt: const Money(cents: -8000),
    ).asRight();

    setUp(() {
      when(() => loadDebtors())
          .thenAnswer((_) async => Right([ana, carlos, lia, marcos]));
    });

    Future<void> openPayment({Debtor? debtor}) => openStep(
      RecordValueStepSetup(kind: RecordKind.theyPaidMe, debtor: debtor),
    );

    Future<void> tapWholeBalance() =>
        send(const RecordValueStepWholeBalanceSelected());

    Future<void> choose(Debtor debtor) =>
        send(RecordValueStepDebtorSelected(debtor: debtor));

    test('offers the whole balance of a person who owes you, with the '
        'amount still empty (AnotarValorPagou)', () async {
      await openPayment(debtor: ana);

      expect(bloc.state.wholeBalance, wholeBalance);
      expect(bloc.state.isWholeBalance, isFalse);
      expect(bloc.state.amount.value, Money.zero);
      expect(bloc.state.showsWholeBalanceHint, isFalse);
    });

    test('follows the first person, chosen on opening (#88)', () async {
      await openPayment();

      expect(bloc.state.selectedDebtor, ana);
      expect(bloc.state.wholeBalance, wholeBalance);
      expect(bloc.state.showsWholeBalanceHint, isFalse);

      await tapWholeBalance();

      expect(bloc.state.amount.value, wholeBalance);
    });

    test('before a person is chosen, gives way to the hint '
        '(AnotarPagouSemPessoa)', () async {
      await openWithNobodyChosen(
        const RecordValueStepSetup(kind: RecordKind.theyPaidMe),
      );

      expect(bloc.state.wholeBalance, isNull);
      expect(bloc.state.showsWholeBalanceHint, isTrue);

      await choose(ana);

      expect(bloc.state.wholeBalance, wholeBalance);
      expect(bloc.state.showsWholeBalanceHint, isFalse);
    });

    test('is hidden for a person who owes nothing, or whom you owe', () async {
      await openPayment(debtor: carlos);
      expect(bloc.state.wholeBalance, isNull);
      expect(bloc.state.showsWholeBalanceHint, isFalse);

      await choose(marcos);
      expect(bloc.state.wholeBalance, isNull);
      expect(bloc.state.showsWholeBalanceHint, isFalse);
    });

    test('is not offered for a debt', () async {
      await openStep(RecordValueStepSetup(debtor: ana));

      expect(bloc.state.wholeBalance, isNull);
    });

    test('is not hinted for a debt with no person yet', () async {
      await openWithNobodyChosen();

      expect(bloc.state.selectedDebtor, isNull);
      expect(bloc.state.showsWholeBalanceHint, isFalse);
    });

    test('tapping it fills the amount with the whole balance and turns it '
        'on', () async {
      await openPayment(debtor: ana);

      await tapWholeBalance();

      expect(bloc.state.amount.value, wholeBalance);
      expect(bloc.state.amount.isValid, isTrue);
      expect(bloc.state.isWholeBalance, isTrue);
    });

    test('tapping it clears an amount error already shown', () async {
      await openPayment(debtor: ana);
      await send(const RecordValueStepContinueRequested());
      expect(bloc.state.amount.showError, isTrue);

      await tapWholeBalance();

      expect(bloc.state.amount.showError, isFalse);
    });

    test(
      'typing another amount turns it off and keeps what was typed',
      () async {
        await openPayment(debtor: ana);
        await tapWholeBalance();

        await send(const RecordValueStepAmountChanged(amount: typed));

        expect(bloc.state.amount.value, typed);
        expect(bloc.state.isWholeBalance, isFalse);
        expect(bloc.state.wholeBalance, wholeBalance);
      },
    );

    test('with it on, the amount follows another person\'s balance', () async {
      await openPayment(debtor: ana);
      await tapWholeBalance();

      await choose(lia);

      expect(bloc.state.amount.value, const Money(cents: 4000));
      expect(bloc.state.isWholeBalance, isTrue);
    });

    test('with it on, a person who owes nothing empties the amount and turns '
        'it off', () async {
      await openPayment(debtor: ana);
      await tapWholeBalance();

      await choose(marcos);

      expect(bloc.state.amount.value, Money.zero);
      expect(bloc.state.isWholeBalance, isFalse);

      await choose(ana);

      expect(bloc.state.amount.value, Money.zero);
    });

    test(
      'with it on, a new person from the sheet empties the amount',
      () async {
        final saved = Debtor.create(id: 9, nickname: 'Rui').asRight();
        when(() => loadDebtors())
            .thenAnswer((_) async => Right([ana, carlos, saved]));
        await openPayment(debtor: ana);
        await tapWholeBalance();

        await send(RecordValueStepPersonAdded(debtor: saved));

        expect(bloc.state.amount.value, Money.zero);
        expect(bloc.state.isWholeBalance, isFalse);
      },
    );

    test('an amount typed by hand stays when the person changes', () async {
      await openPayment(debtor: ana);
      await send(const RecordValueStepAmountChanged(amount: typed));

      await choose(lia);

      expect(bloc.state.amount.value, typed);
      expect(bloc.state.isWholeBalance, isFalse);
    });

    test('switching to "Me deve" turns it off and keeps the amount', () async {
      await openPayment(debtor: ana);
      await tapWholeBalance();

      await send(const RecordValueStepKindChanged(kind: RecordKind.theyOweMe));

      expect(bloc.state.amount.value, wholeBalance);
      expect(bloc.state.isWholeBalance, isFalse);
      expect(bloc.state.wholeBalance, isNull);
    });

    test('back from the review of a payment of the whole balance, it starts '
        'on', () async {
      await openStep(
        RecordValueStepSetup(
          mode: RecordValueStepMode.review,
          kind: RecordKind.theyPaidMe,
          debtor: ana,
          amount: wholeBalance,
        ),
      );

      expect(bloc.state.isWholeBalance, isTrue);
    });

    group('when editing a saved payment', () {
      // Ana paid R$ 80,00 of her R$ 95,00: she still owes R$ 15,00.
      final payment = PaymentRecord(
        id: 8,
        amount: RecordAmount.create(typed).asRight(),
        date: DateTime(2026, 12, 5),
        paymentMethod: PaymentMethod.pix,
      );
      final anaAfterPaying = Debtor.create(
        id: 1,
        nickname: 'Ana Paula',
        totalDebt: const Money(cents: 1500),
      ).asRight();

      Future<void> openEdit({Money amount = typed}) => openStep(
        RecordValueStepSetup(
          mode: RecordValueStepMode.edit,
          kind: RecordKind.theyPaidMe,
          debtor: anaAfterPaying,
          amount: amount,
          recordToEdit: payment,
        ),
      );

      test('offers the balance without the payment, and starts off when the '
          'payment paid less', () async {
        await openEdit();

        expect(bloc.state.wholeBalance, wholeBalance);
        expect(bloc.state.isWholeBalance, isFalse);

        await tapWholeBalance();

        expect(bloc.state.amount.value, wholeBalance);
      });

      test('starts on when the amount pays the whole balance', () async {
        await openEdit(amount: wholeBalance);

        expect(bloc.state.isWholeBalance, isTrue);
      });
    });

    test(
      'is not hinted in the first record, whose person owes nothing yet',
      () async {
        when(() => loadDebtors()).thenAnswer((_) async => const Right([]));

        await openPayment();

        expect(bloc.state.isFirstRecord, isTrue);
        expect(bloc.state.showsWholeBalanceHint, isFalse);
      },
    );
  });
}
