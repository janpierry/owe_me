import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:owe_me/src/core/error/failures/failures.dart';
import 'package:owe_me/src/core/presentation/extensions/dartz_extensions.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/entities/favorite_description.dart';
import 'package:owe_me/src/domain/entities/monetary_record.dart';
import 'package:owe_me/src/domain/enums/owe_type.dart';
import 'package:owe_me/src/domain/enums/payment_method.dart';
import 'package:owe_me/src/domain/use_cases/favorite_descriptions/add_favorite_description.dart';
import 'package:owe_me/src/domain/use_cases/favorite_descriptions/load_debtor_favorite_credits.dart';
import 'package:owe_me/src/domain/use_cases/favorite_descriptions/load_debtor_favorite_debts.dart';
import 'package:owe_me/src/domain/use_cases/favorite_descriptions/remove_favorite_description.dart';
import 'package:owe_me/src/domain/use_cases/monetary_record/add_monetary_record_and_update_debtor.dart';
import 'package:owe_me/src/domain/use_cases/monetary_record/edit_monetary_record_and_update_debtor.dart';
import 'package:owe_me/src/domain/use_cases/monetary_record/load_last_payment_method.dart';
import 'package:owe_me/src/domain/use_cases/monetary_record/remove_monetary_record_and_update_debtor.dart';
import 'package:owe_me/src/domain/use_cases/recurring_owe_record/add_recurring_owe_record.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';
import 'package:owe_me/src/domain/value_objects/record_amount.dart';
import 'package:owe_me/src/domain/value_objects/year_month.dart';
import 'package:owe_me/src/presentation/blocs/record_flow/review_step/record_review_step_bloc.dart';
import 'package:owe_me/src/presentation/models/drafts/record_draft.dart';
import 'package:owe_me/src/presentation/models/enums/form_status.dart';
import 'package:owe_me/src/presentation/models/enums/record_date_option.dart';
import 'package:owe_me/src/presentation/models/enums/record_kind.dart';
import 'package:owe_me/src/presentation/models/record_flow/balance_preview.dart';
import 'package:owe_me/src/presentation/models/record_flow/favorite_change.dart';
import 'package:owe_me/src/presentation/models/record_flow/record_flow_result.dart';
import 'package:owe_me/src/presentation/models/record_flow/record_repetition.dart';
import 'package:owe_me/src/presentation/models/record_flow/record_review_step_setup.dart';
import 'package:owe_me/src/presentation/models/record_flow/record_value_step_setup.dart';
import 'package:owe_me/src/domain/entities/recurring_owe_record.dart';
import 'package:owe_me/src/domain/value_objects/recurrence_rule.dart';

class MockAddRecurringOweRecord extends Mock implements AddRecurringOweRecord {}

class MockAddMonetaryRecordAndUpdateDebtor extends Mock
    implements AddMonetaryRecordAndUpdateDebtor {}

class MockEditMonetaryRecordAndUpdateDebtor extends Mock
    implements EditMonetaryRecordAndUpdateDebtor {}

class MockRemoveMonetaryRecordAndUpdateDebtor extends Mock
    implements RemoveMonetaryRecordAndUpdateDebtor {}

class MockLoadDebtorFavoriteDebts extends Mock
    implements LoadDebtorFavoriteDebts {}

class MockLoadDebtorFavoriteCredits extends Mock
    implements LoadDebtorFavoriteCredits {}

class MockAddFavoriteDescription extends Mock
    implements AddFavoriteDescription {}

class MockRemoveFavoriteDescription extends Mock
    implements RemoveFavoriteDescription {}

class MockLoadLastPaymentMethod extends Mock implements LoadLastPaymentMethod {}

class FakeFavoriteDescription extends Fake implements FavoriteDescription {}

class FakeAddFavoriteDescriptionParams extends Fake
    implements AddFavoriteDescriptionParams {}

Debtor person(int id, String nickname, {int cents = 0}) => Debtor.create(
  id: id,
  nickname: nickname,
  totalDebt: Money(cents: cents),
).asRight();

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
  late MockAddRecurringOweRecord addRecurrence;
  // Sunday, 13 December 2026, at 14:30: "Hoje" in these tests.
  final now = DateTime(2026, 12, 13, 14, 30);
  final today = DateTime(2026, 12, 13);
  final yesterday = DateTime(2026, 12, 12);

  // Ana Paula owes R$ 95,00 (`AnotarResumo`).
  final ana = person(1, 'Ana Paula', cents: 9500);

  final almoco = favorite(1, 'Almoço');
  final pizza = favorite(2, 'Pizza de sexta');

  // A saved debt, made by a recurrence, as the person page passes it to edit.
  final cinema = OweRecord.create(
    id: 7,
    amount: RecordAmount.create(const Money(cents: 4500)).asRight(),
    description: 'Cinema',
    date: DateTime(2026, 12, 2, 20, 15),
    oweType: OweType.debt,
    recurrenceId: 3,
    recurrencePeriod: YearMonth(2026, 12),
  ).asRight();

  /// The id a new record is saved under.
  const newRecordId = 41;

  late MockAddMonetaryRecordAndUpdateDebtor addRecord;
  late MockEditMonetaryRecordAndUpdateDebtor editRecord;
  late MockRemoveMonetaryRecordAndUpdateDebtor removeRecord;
  late MockLoadDebtorFavoriteDebts loadFavoriteDebts;
  late MockLoadDebtorFavoriteCredits loadFavoriteCredits;
  late MockAddFavoriteDescription addFavorite;
  late MockRemoveFavoriteDescription removeFavorite;
  late MockLoadLastPaymentMethod loadLastPaymentMethod;
  late DateTime clock;
  late RecordReviewStepBloc bloc;
  late List<RecordReviewStepState> states;
  late StreamSubscription<RecordReviewStepState> statesSubscription;

  setUpAll(() {
    registerFallbackValue(ana);
    registerFallbackValue(cinema);
    registerFallbackValue(FakeFavoriteDescription());
    registerFallbackValue(FakeAddFavoriteDescriptionParams());
  });

  setUp(() {
    addRecurrence = MockAddRecurringOweRecord();
    clock = now;
    addRecord = MockAddMonetaryRecordAndUpdateDebtor();
    editRecord = MockEditMonetaryRecordAndUpdateDebtor();
    removeRecord = MockRemoveMonetaryRecordAndUpdateDebtor();
    loadFavoriteDebts = MockLoadDebtorFavoriteDebts();
    loadFavoriteCredits = MockLoadDebtorFavoriteCredits();
    addFavorite = MockAddFavoriteDescription();
    removeFavorite = MockRemoveFavoriteDescription();
    when(() => loadFavoriteDebts(any()))
        .thenAnswer((_) async => Right([pizza, almoco]));
    when(() => loadFavoriteCredits(any()))
        .thenAnswer((_) async => const Right([]));
    when(() => removeFavorite(any()))
        .thenAnswer((_) async => const Right(null));
    loadLastPaymentMethod = MockLoadLastPaymentMethod();
    when(() => loadLastPaymentMethod())
        .thenAnswer((_) async => const Right(PaymentMethod.cash));
  });

  tearDown(() async {
    await statesSubscription.cancel();
    await bloc.close();
  });

  OweRecordDraft draft({
    int cents = 3200,
    String? description = 'Almoço',
    OweType oweType = OweType.debt,
    DateTime? date,
  }) {
    return OweRecordDraft(
      amount: Money(cents: cents),
      description: description,
      oweType: oweType,
      date: date,
    );
  }

  /// Opens the step as the container does: builds the bloc from a setup and
  /// tells it it opened.
  Future<void> openStep({
    Debtor? debtor,
    RecordDraft? recordDraft,
    MonetaryRecord? recordToEdit,
    RecurringOweRecord? sourceRecurrence,
  }) async {
    bloc = RecordReviewStepBloc(
      setup: RecordReviewStepSetup(
        debtor: debtor ?? ana,
        draft: recordDraft ?? draft(),
        recordToEdit: recordToEdit,
        sourceRecurrence: sourceRecurrence,
      ),
      addMonetaryRecordAndUpdateDebtor: addRecord,
      editMonetaryRecordAndUpdateDebtor: editRecord,
      removeMonetaryRecordAndUpdateDebtor: removeRecord,
      loadDebtorFavoriteDebts: loadFavoriteDebts,
      loadDebtorFavoriteCredits: loadFavoriteCredits,
      addFavoriteDescription: addFavorite,
      removeFavoriteDescription: removeFavorite,
      loadLastPaymentMethod: loadLastPaymentMethod,
      addRecurringOweRecord: addRecurrence,
      now: () => clock,
    );
    states = [];
    statesSubscription = bloc.stream.listen(states.add);
    bloc.add(const RecordReviewStepOpened());
    await pumpEventQueue();
  }

  /// Opens the edit of [cinema], with Ana's balance already counting it.
  Future<void> openEdit({OweRecordDraft? recordDraft}) => openStep(
    recordDraft: recordDraft ?? OweRecordDraft.fromEntity(cinema),
    recordToEdit: cinema,
  );

  Future<void> send(RecordReviewStepEvent event) async {
    bloc.add(event);
    await pumpEventQueue();
  }

  Future<void> selectDate(RecordDateOption option) =>
      send(RecordReviewStepDateOptionSelected(option: option));

  Future<void> pickDate(DateTime date) =>
      send(RecordReviewStepDatePicked(date: date));

  Future<void> save() => send(const RecordReviewStepSaveRequested());

  /// Saving answers with Ana's updated balance, and the record under id
  /// [newRecordId].
  void stubAdd(Future<Either<Failure, Debtor>> Function() answer) {
    when(
      () => addRecord(
        monetaryRecord: any(named: 'monetaryRecord'),
        recordDebtor: any(named: 'recordDebtor'),
      ),
    ).thenAnswer((invocation) async {
      final record =
          invocation.namedArguments[#monetaryRecord] as MonetaryRecord;
      return (await answer()).map(
        (debtor) => (record: record.withId(newRecordId), debtor: debtor),
      );
    });
  }

  void stubEdit(Future<Either<Failure, Debtor>> Function() answer) {
    when(
      () => editRecord(
        newMonetaryRecord: any(named: 'newMonetaryRecord'),
        oldMonetaryRecord: any(named: 'oldMonetaryRecord'),
        recordDebtor: any(named: 'recordDebtor'),
      ),
    ).thenAnswer((_) => answer());
  }

  /// The record handed to the add use case.
  OweRecord savedRecord() =>
      verify(
            () => addRecord(
              monetaryRecord: captureAny(named: 'monetaryRecord'),
              recordDebtor: any(named: 'recordDebtor'),
            ),
          ).captured.single
          as OweRecord;

  group('the date chips', () {
    test('a new record starts on "Hoje", at the current time', () async {
      await openStep();

      expect(bloc.state.dateOption, RecordDateOption.today);
      expect(bloc.state.date, now);
      expect(bloc.state.today, today);
    });

    test('"Ontem" moves the record to yesterday, at midnight', () async {
      await openStep();

      await selectDate(RecordDateOption.yesterday);

      expect(bloc.state.dateOption, RecordDateOption.yesterday);
      expect(bloc.state.date, yesterday);
    });

    test('"Ontem" crosses into the month before', () async {
      clock = DateTime(2027, 3, 1, 9);
      await openStep();

      await selectDate(RecordDateOption.yesterday);

      expect(bloc.state.date, DateTime(2027, 2, 28));
    });

    test(
      '"Hoje" brings the record back to today, at the current time',
      () async {
        await openStep();
        await selectDate(RecordDateOption.yesterday);

        clock = DateTime(2026, 12, 13, 15);
        await selectDate(RecordDateOption.today);

        expect(bloc.state.dateOption, RecordDateOption.today);
        expect(bloc.state.date, DateTime(2026, 12, 13, 15));
      },
    );

    test('tapping the chip that is on keeps the date as it was', () async {
      await openStep();

      clock = DateTime(2026, 12, 13, 15);
      await selectDate(RecordDateOption.today);

      expect(bloc.state.date, now);
    });

    test('a past day from the picker turns "Outra data" on', () async {
      await openStep();

      await pickDate(DateTime(2026, 11, 28));

      expect(bloc.state.dateOption, RecordDateOption.other);
      expect(bloc.state.date, DateTime(2026, 11, 28));
    });

    test(
      'yesterday or today from the picker turns their own chip on',
      () async {
        await openStep();

        await pickDate(yesterday);
        expect(bloc.state.dateOption, RecordDateOption.yesterday);

        await pickDate(today);
        expect(bloc.state.dateOption, RecordDateOption.today);
        expect(bloc.state.date, now);
      },
    );

    test('refuses a future day', () async {
      await openStep();
      await pickDate(DateTime(2026, 11, 28));

      await pickDate(DateTime(2026, 12, 14));

      expect(bloc.state.date, DateTime(2026, 11, 28));
      expect(bloc.state.dateOption, RecordDateOption.other);
    });

    test('a saved record starts on its own date', () async {
      await openEdit();

      expect(bloc.state.date, DateTime(2026, 12, 2, 20, 15));
      expect(bloc.state.dateOption, RecordDateOption.other);
    });

    test('the record is saved with the chosen date', () async {
      stubAdd(() async => Right(person(1, 'Ana Paula', cents: 12700)));
      await openStep();
      await pickDate(DateTime(2026, 11, 28));

      await save();

      expect(savedRecord().date, DateTime(2026, 11, 28));
    });
  });

  group('the balance preview', () {
    test('"Me deve" adds to what the person owes', () async {
      await openStep();

      expect(
        bloc.state.balancePreview,
        const BalancePreview(
          now: Money(cents: 9500),
          after: Money(cents: 12700),
        ),
      );
    });

    test('"Eu devo" takes from what the person owes', () async {
      await openStep(recordDraft: draft(oweType: OweType.credit));

      expect(
        bloc.state.balancePreview,
        const BalancePreview(
          now: Money(cents: 9500),
          after: Money(cents: 6300),
        ),
      );
    });

    test('"Me deve" crosses zero when you owed the person less', () async {
      // You owe Marcos R$ 80,00; he now owes you R$ 20,00.
      await openStep(
        debtor: person(2, 'Marcos', cents: -8000),
        recordDraft: draft(cents: 10000),
      );

      expect(
        bloc.state.balancePreview,
        const BalancePreview(
          now: Money(cents: -8000),
          after: Money(cents: 2000),
        ),
      );
    });

    test('"Eu devo" crosses zero when the person owed you less', () async {
      // Bia owes you R$ 30,00; now you owe her R$ 20,00.
      await openStep(
        debtor: person(3, 'Bia', cents: 3000),
        recordDraft: draft(cents: 5000, oweType: OweType.credit),
      );

      expect(
        bloc.state.balancePreview,
        const BalancePreview(
          now: Money(cents: 3000),
          after: Money(cents: -2000),
        ),
      );
    });

    test('settles at zero', () async {
      await openStep(
        debtor: person(3, 'Bia', cents: 3000),
        recordDraft: draft(cents: 3000, oweType: OweType.credit),
      );

      expect(bloc.state.balancePreview?.after, Money.zero);
    });

    test('when editing, the new amount replaces the old one', () async {
      // Ana's R$ 95,00 already counts the R$ 45,00 of the cinema
      // (`EditarRegistro`).
      await openEdit(
        recordDraft: OweRecordDraft.fromEntity(cinema)
            .copyWith(amount: const Money(cents: 5400)),
      );

      expect(
        bloc.state.balancePreview,
        const BalancePreview(
          now: Money(cents: 9500),
          after: Money(cents: 10400),
        ),
      );
    });

    test('follows a new person, type and amount from the first step', () async {
      await openStep();
      final bia = person(3, 'Bia', cents: 3000);

      await send(
        RecordReviewStepValueChanged(
          result: RecordValueStepResult(
            kind: RecordKind.iOweThem,
            debtor: bia,
            amount: const Money(cents: 5000),
          ),
        ),
      );

      expect(bloc.state.debtor, bia);
      expect(bloc.state.kind, RecordKind.iOweThem);
      expect(bloc.state.setup.draft.amount, const Money(cents: 5000));
      expect(bloc.state.description, 'Almoço');
      expect(
        bloc.state.balancePreview,
        const BalancePreview(
          now: Money(cents: 3000),
          after: Money(cents: -2000),
        ),
      );
    });
  });

  group('editing: the balance and "Antes"', () {
    test('an untouched edit leaves the balance as it is, and shows no '
        '"Antes"', () async {
      await openEdit();

      expect(
        bloc.state.balancePreview,
        const BalancePreview(
          now: Money(cents: 9500),
          after: Money(cents: 9500),
        ),
      );
      expect(bloc.state.amountBefore, isNull);
    });

    test('a new amount shows the saved one as "Antes"', () async {
      await openEdit(
        recordDraft: OweRecordDraft.fromEntity(cinema)
            .copyWith(amount: const Money(cents: 5400)),
      );

      expect(bloc.state.amountBefore, const Money(cents: 4500));
    });

    test(
      '"Antes" goes away when the amount is set back to the saved one',
      () async {
        await openEdit(
          recordDraft: OweRecordDraft.fromEntity(cinema)
              .copyWith(amount: const Money(cents: 5400)),
        );

        await send(
          RecordReviewStepValueChanged(
            result: RecordValueStepResult(
              kind: RecordKind.theyOweMe,
              debtor: ana,
              amount: const Money(cents: 4500),
            ),
          ),
        );

        expect(bloc.state.amountBefore, isNull);
      },
    );

    test('a new record never shows "Antes"', () async {
      await openStep();

      expect(bloc.state.amountBefore, isNull);
    });

    test('turning a "Me deve" into "Eu devo" takes the old amount out and the '
        'new one off', () async {
      // Ana's R\$ 95,00 counts the R\$ 45,00 cinema: without it R\$ 50,00,
      // and R\$ 45,00 the other way leaves R\$ 5,00.
      await openEdit(
        recordDraft: OweRecordDraft.fromEntity(cinema)
            .copyWith(oweType: OweType.credit),
      );

      expect(
        bloc.state.balancePreview,
        const BalancePreview(now: Money(cents: 9500), after: Money(cents: 500)),
      );
      expect(bloc.state.amountBefore, isNull);
    });
  });

  group('deleting, when editing', () {
    final anaWithoutCinema = person(1, 'Ana Paula', cents: 5000);

    void stubRemove(Future<Either<Failure, Debtor>> Function() answer) {
      when(
        () => removeRecord(
          monetaryRecord: any(named: 'monetaryRecord'),
          recordDebtor: any(named: 'recordDebtor'),
        ),
      ).thenAnswer((_) => answer());
    }

    Future<void> delete() => send(const RecordReviewStepDeleteRequested());

    test('"Excluir" is on when editing', () async {
      await openEdit();

      expect(bloc.state.canDelete, isTrue);
    });

    test('a new record has no "Excluir"', () async {
      await openStep();

      expect(bloc.state.canDelete, isFalse);
    });

    test('deletes the record as saved, whatever was changed, and hands it '
        'back with the new balance (RegistroExcluido)', () async {
      stubRemove(() async => Right(anaWithoutCinema));
      await openEdit(
        recordDraft: OweRecordDraft.fromEntity(cinema)
            .copyWith(amount: const Money(cents: 5400)),
      );

      await delete();

      verify(() => removeRecord(monetaryRecord: cinema, recordDebtor: ana))
          .called(1);
      verifyNever(
        () => editRecord(
          newMonetaryRecord: any(named: 'newMonetaryRecord'),
          oldMonetaryRecord: any(named: 'oldMonetaryRecord'),
          recordDebtor: any(named: 'recordDebtor'),
        ),
      );
      expect(states.map((state) => state.deleteStatus), [
        FormStatus.initial, // the favorites loaded
        FormStatus.loading,
        FormStatus.success,
      ]);
      expect(
        bloc.state.result,
        RecordDeleted(record: cinema, debtor: anaWithoutCinema),
      );
      expect(bloc.state.canSave, isFalse);
      expect(bloc.state.canDelete, isFalse);
    });

    test('a new record has nothing to delete', () async {
      await openStep();

      await delete();

      verifyNever(
        () => removeRecord(
          monetaryRecord: any(named: 'monetaryRecord'),
          recordDebtor: any(named: 'recordDebtor'),
        ),
      );
      expect(bloc.state.deleteStatus, FormStatus.initial);
    });

    test('a failure says so, and lets the user try again', () async {
      stubRemove(() async => const Left(DefaultFailure()));
      await openEdit();

      await delete();

      expect(bloc.state.deleteStatus, FormStatus.error);
      expect(bloc.state.result, isNull);
      expect(bloc.state.canDelete, isTrue);
      expect(bloc.state.canSave, isTrue);

      stubRemove(() async => Right(anaWithoutCinema));
      await delete();

      expect(bloc.state.deleteStatus, FormStatus.success);
    });

    test('a double tap deletes once, and nothing saves meanwhile', () async {
      final deleting = Completer<Either<Failure, Debtor>>();
      stubRemove(() => deleting.future);
      await openEdit();

      bloc
        ..add(const RecordReviewStepDeleteRequested())
        ..add(const RecordReviewStepDeleteRequested())
        ..add(const RecordReviewStepSaveRequested());
      await pumpEventQueue();
      expect(bloc.state.isBusy, isTrue);
      deleting.complete(Right(anaWithoutCinema));
      await pumpEventQueue();

      verify(
        () => removeRecord(
          monetaryRecord: any(named: 'monetaryRecord'),
          recordDebtor: any(named: 'recordDebtor'),
        ),
      ).called(1);
      verifyNever(
        () => editRecord(
          newMonetaryRecord: any(named: 'newMonetaryRecord'),
          oldMonetaryRecord: any(named: 'oldMonetaryRecord'),
          recordDebtor: any(named: 'recordDebtor'),
        ),
      );
    });

    test('while saving, "Excluir" does nothing', () async {
      final saving = Completer<Either<Failure, Debtor>>();
      stubEdit(() => saving.future);
      await openEdit();

      bloc
        ..add(const RecordReviewStepSaveRequested())
        ..add(const RecordReviewStepDeleteRequested());
      await pumpEventQueue();
      expect(bloc.state.canDelete, isFalse);
      saving.complete(Right(ana));
      await pumpEventQueue();

      verifyNever(
        () => removeRecord(
          monetaryRecord: any(named: 'monetaryRecord'),
          recordDebtor: any(named: 'recordDebtor'),
        ),
      );
      expect(bloc.state.result, isA<RecordEdited>());
    });

    test('a payment is deleted as saved, method and all', () async {
      final payment = PaymentRecord(
        id: 8,
        amount: RecordAmount.create(const Money(cents: 9500)).asRight(),
        date: DateTime(2026, 12, 5),
        paymentMethod: PaymentMethod.pix,
      );
      stubRemove(() async => Right(person(1, 'Ana Paula', cents: 19000)));
      await openStep(
        recordDraft: PaymentRecordDraft.fromEntity(payment),
        recordToEdit: payment,
      );

      await delete();

      expect(bloc.state.result, isA<RecordDeleted>());
      expect(bloc.state.result!.record, payment);
    });
  });

  group('saving a new record', () {
    final updatedAna = person(1, 'Ana Paula', cents: 12700);

    test('saves it for the person and hands back the record, with the id it '
        'was saved under, and the new balance', () async {
      stubAdd(() async => Right(updatedAna));
      await openStep();

      await save();

      final record =
          verify(
                () => addRecord(
                  monetaryRecord: captureAny(named: 'monetaryRecord'),
                  recordDebtor: ana,
                ),
              ).captured.single
              as OweRecord;
      expect(record.id, isNull);
      expect(record.amount.value, const Money(cents: 3200));
      expect(record.description, 'Almoço');
      expect(record.oweType, OweType.debt);
      expect(record.date, now);
      verifyNever(
        () => editRecord(
          newMonetaryRecord: any(named: 'newMonetaryRecord'),
          oldMonetaryRecord: any(named: 'oldMonetaryRecord'),
          recordDebtor: any(named: 'recordDebtor'),
        ),
      );
      expect(states.map((state) => state.saveStatus), [
        FormStatus.initial, // the favorites loaded
        FormStatus.loading,
        FormStatus.success,
      ]);
      expect(
        bloc.state.result,
        RecordAdded(record: record.withId(newRecordId), debtor: updatedAna),
      );
      expect(bloc.state.result!.record.id, newRecordId);
    });

    test('saves a record with no description', () async {
      stubAdd(() async => Right(updatedAna));
      await openStep(recordDraft: draft(description: null));

      await save();

      expect(savedRecord().description, isNull);
    });

    test('reports a failure, and lets the user try again', () async {
      stubAdd(() async => const Left(DefaultFailure()));
      await openStep();

      await save();

      expect(bloc.state.saveStatus, FormStatus.error);
      expect(bloc.state.result, isNull);
      expect(bloc.state.isSaving, isFalse);

      stubAdd(() async => Right(updatedAna));
      await save();

      expect(bloc.state.saveStatus, FormStatus.success);
      verify(
        () => addRecord(
          monetaryRecord: any(named: 'monetaryRecord'),
          recordDebtor: any(named: 'recordDebtor'),
        ),
      ).called(2);
    });

    test('a double tap saves once', () async {
      final saving = Completer<Either<Failure, Debtor>>();
      stubAdd(() => saving.future);
      await openStep();

      bloc
        ..add(const RecordReviewStepSaveRequested())
        ..add(const RecordReviewStepSaveRequested());
      await pumpEventQueue();
      expect(bloc.state.isSaving, isTrue);

      saving.complete(Right(updatedAna));
      await pumpEventQueue();

      verify(
        () => addRecord(
          monetaryRecord: any(named: 'monetaryRecord'),
          recordDebtor: any(named: 'recordDebtor'),
        ),
      ).called(1);
      expect(bloc.state.saveStatus, FormStatus.success);
    });

    test('once saved, another tap saves nothing', () async {
      stubAdd(() async => Right(updatedAna));
      await openStep();
      await save();

      await save();

      verify(
        () => addRecord(
          monetaryRecord: any(named: 'monetaryRecord'),
          recordDebtor: any(named: 'recordDebtor'),
        ),
      ).called(1);
      expect(bloc.state.isSaving, isTrue);
    });
  });

  group('saving an edit', () {
    final updatedAna = person(1, 'Ana Paula', cents: 10400);

    test('saves over the record, keeping its id and recurrence, and hands '
        'back the edit', () async {
      stubEdit(() async => Right(updatedAna));
      await openEdit(
        recordDraft: OweRecordDraft.fromEntity(cinema)
            .copyWith(amount: const Money(cents: 5400)),
      );

      await save();

      final captured = verify(
        () => editRecord(
          newMonetaryRecord: captureAny(named: 'newMonetaryRecord'),
          oldMonetaryRecord: captureAny(named: 'oldMonetaryRecord'),
          recordDebtor: captureAny(named: 'recordDebtor'),
        ),
      ).captured;
      final expected = cinema
          .copyWith(
            amount: RecordAmount.create(const Money(cents: 5400)).asRight(),
          )
          .asRight();
      expect(captured, [expected, cinema, ana]);
      expect((captured.first as OweRecord).recurrenceId, 3);
      verifyNever(
        () => addRecord(
          monetaryRecord: any(named: 'monetaryRecord'),
          recordDebtor: any(named: 'recordDebtor'),
        ),
      );
      // The saved version comes along, for "Desfazer".
      expect(
        bloc.state.result,
        RecordEdited(record: expected, previous: cinema, debtor: updatedAna),
      );
    });

    test('a new date and no description are saved over the record', () async {
      stubEdit(() async => Right(updatedAna));
      await openEdit();
      await selectDate(RecordDateOption.yesterday);
      await send(const RecordReviewStepDescriptionChanged(description: null));

      await save();

      final saved =
          verify(
                () => editRecord(
                  newMonetaryRecord: captureAny(named: 'newMonetaryRecord'),
                  oldMonetaryRecord: any(named: 'oldMonetaryRecord'),
                  recordDebtor: any(named: 'recordDebtor'),
                ),
              ).captured.single
              as OweRecord;
      expect(saved.id, 7);
      expect(saved.date, yesterday);
      expect(saved.description, isNull);
    });

    test('a double tap saves once', () async {
      final saving = Completer<Either<Failure, Debtor>>();
      stubEdit(() => saving.future);
      await openEdit();

      bloc
        ..add(const RecordReviewStepSaveRequested())
        ..add(const RecordReviewStepSaveRequested());
      await pumpEventQueue();
      saving.complete(Right(updatedAna));
      await pumpEventQueue();

      verify(
        () => editRecord(
          newMonetaryRecord: any(named: 'newMonetaryRecord'),
          oldMonetaryRecord: any(named: 'oldMonetaryRecord'),
          recordDebtor: any(named: 'recordDebtor'),
        ),
      ).called(1);
    });
  });

  group('the description and its star', () {
    test('loads the person\'s favorite debts, and fills the star for a '
        'description that is one, ignoring case and accents', () async {
      await openStep(recordDraft: draft(description: 'almoco'));

      verify(() => loadFavoriteDebts(ana)).called(1);
      expect(bloc.state.showsStar, isTrue);
      expect(bloc.state.isFavorite, isTrue);
      expect(bloc.state.matchingFavorite, almoco);
    });

    test('loads the favorite credits for "Eu devo"', () async {
      await openStep(recordDraft: draft(oweType: OweType.credit));

      verify(() => loadFavoriteCredits(ana)).called(1);
      verifyNever(() => loadFavoriteDebts(any()));
      expect(bloc.state.isFavorite, isFalse);
    });

    test('has no star without a description', () async {
      await openStep(recordDraft: draft(description: null));

      expect(bloc.state.description, isNull);
      expect(bloc.state.showsStar, isFalse);
    });

    test('has no star when the favorites fail to load', () async {
      when(() => loadFavoriteDebts(any()))
          .thenAnswer((_) async => const Left(DefaultFailure()));

      await openStep();

      expect(bloc.state.favoritesStatus, FormStatus.error);
      expect(bloc.state.showsStar, isFalse);
    });

    test('the star saves a new description as a favorite, and "Desfazer" '
        'takes it out', () async {
      final cafe = favorite(9, 'Café');
      when(() => addFavorite(any())).thenAnswer((_) async => Right(cafe));
      await openStep(recordDraft: draft(description: 'Café'));
      expect(bloc.state.isFavorite, isFalse);

      await send(const RecordReviewStepStarPressed());

      final params =
          verify(() => addFavorite(captureAny())).captured.single
              as AddFavoriteDescriptionParams;
      expect(params.debtor, ana);
      expect(params.favoriteDescription.description, 'Café');
      expect(bloc.state.isFavorite, isTrue);
      expect(states.map((state) => state.favoriteChange).nonNulls, [
        FavoriteSaved(cafe),
      ]);

      await send(RecordReviewStepUndoRequested(change: FavoriteSaved(cafe)));

      verify(() => removeFavorite(cafe)).called(1);
      expect(bloc.state.isFavorite, isFalse);
    });

    test('the star takes a favorite out', () async {
      await openStep();

      await send(const RecordReviewStepStarPressed());

      verify(() => removeFavorite(almoco)).called(1);
      expect(bloc.state.isFavorite, isFalse);
      expect(states.map((state) => state.favoriteChange).nonNulls, [
        FavoriteRemoved(almoco, index: 1),
      ]);
    });

    test('reports a favorite that could not be saved', () async {
      when(() => addFavorite(any()))
          .thenAnswer((_) async => const Left(DefaultFailure()));
      await openStep(recordDraft: draft(description: 'Café'));

      await send(const RecordReviewStepStarPressed());

      expect(states.map((state) => state.favoriteChangeError).nonNulls, [
        FavoriteChangeError.save,
      ]);
      expect(bloc.state.isFavorite, isFalse);
    });

    test('a new description from the second step replaces the old one, and '
        'the favorites load again', () async {
      await openStep();

      await send(
        const RecordReviewStepDescriptionChanged(description: 'Pizza de sexta'),
      );

      expect(bloc.state.description, 'Pizza de sexta');
      expect(bloc.state.matchingFavorite, pizza);
      verify(() => loadFavoriteDebts(ana)).called(2);
    });

    test('an empty description from the second step leaves none', () async {
      await openStep();

      await send(const RecordReviewStepDescriptionChanged(description: '  '));

      expect(bloc.state.description, isNull);
      expect((bloc.state.setup.draft as OweRecordDraft).description, isNull);
    });

    test('a new person from the first step loads their favorites', () async {
      await openStep();
      final bia = person(3, 'Bia');

      await send(
        RecordReviewStepValueChanged(
          result: RecordValueStepResult(
            kind: RecordKind.theyOweMe,
            debtor: bia,
            amount: const Money(cents: 3200),
          ),
        ),
      );

      verify(() => loadFavoriteDebts(bia)).called(1);
    });

    test('the date stays when the description changes', () async {
      await openStep();
      await selectDate(RecordDateOption.yesterday);

      await send(
        const RecordReviewStepDescriptionChanged(description: 'Pizza'),
      );

      expect(bloc.state.date, yesterday);
    });
  });

  group('a payment', () {
    // Ana paid her R$ 95,00 by Pix (`AnotarResumoPagou`).
    final pixPayment = PaymentRecord(
      id: 8,
      amount: RecordAmount.create(const Money(cents: 9500)).asRight(),
      date: DateTime(2026, 12, 5, 10),
      paymentMethod: PaymentMethod.pix,
    );

    PaymentRecordDraft payment({int cents = 9500, PaymentMethod? method}) =>
        PaymentRecordDraft(
          amount: Money(cents: cents),
          paymentMethod: method,
        );

    Future<void> openPayment({int cents = 9500, Debtor? debtor}) => openStep(
      debtor: debtor,
      recordDraft: payment(cents: cents),
    );

    /// Opens the edit of [pixPayment]: Ana's balance already counts it, so
    /// she owes nothing.
    Future<void> openPaymentEdit({PaymentRecordDraft? recordDraft}) => openStep(
      debtor: person(1, 'Ana Paula'),
      recordDraft: recordDraft ?? PaymentRecordDraft.fromEntity(pixPayment),
      recordToEdit: pixPayment,
    );

    group('the method, "Como"', () {
      test('starts on the method of the latest payment (#45)', () async {
        await openPayment();

        expect(bloc.state.paymentMethod, PaymentMethod.cash);
        verify(() => loadLastPaymentMethod()).called(1);
      });

      test('starts on Pix before the first payment', () async {
        when(() => loadLastPaymentMethod())
            .thenAnswer((_) async => const Right(null));

        await openPayment();

        expect(bloc.state.paymentMethod, PaymentMethod.pix);
      });

      test('starts on Pix when the latest payment can\'t be read', () async {
        when(() => loadLastPaymentMethod())
            .thenAnswer((_) async => const Left(DefaultFailure()));

        await openPayment();

        expect(bloc.state.paymentMethod, PaymentMethod.pix);
      });

      test(
        'is none, and "Anotar" off, until the latest payment is read',
        () async {
          final reading = Completer<Either<Failure, PaymentMethod?>>();
          when(() => loadLastPaymentMethod()).thenAnswer((_) => reading.future);
          await openPayment();

          expect(bloc.state.paymentMethod, isNull);
          expect(bloc.state.canSave, isFalse);

          reading.complete(const Right(PaymentMethod.cash));
          await pumpEventQueue();

          expect(bloc.state.paymentMethod, PaymentMethod.cash);
          expect(bloc.state.canSave, isTrue);
        },
      );

      test('a segment tapped while it loads wins', () async {
        final reading = Completer<Either<Failure, PaymentMethod?>>();
        when(() => loadLastPaymentMethod()).thenAnswer((_) => reading.future);
        await openPayment();

        await send(
          const RecordReviewStepPaymentMethodSelected(
            method: PaymentMethod.pix,
          ),
        );
        reading.complete(const Right(PaymentMethod.cash));
        await pumpEventQueue();

        expect(bloc.state.paymentMethod, PaymentMethod.pix);
      });

      test('a tapped segment becomes the method', () async {
        await openPayment();

        await send(
          const RecordReviewStepPaymentMethodSelected(
            method: PaymentMethod.pix,
          ),
        );

        expect(bloc.state.paymentMethod, PaymentMethod.pix);
      });

      test('an edit keeps the saved method, without reading the latest '
          'payment', () async {
        await openPaymentEdit();

        expect(bloc.state.paymentMethod, PaymentMethod.pix);
        verifyNever(() => loadLastPaymentMethod());
      });

      test('a debt has none, and never reads the latest payment', () async {
        await openStep();

        expect(bloc.state.paymentMethod, isNull);
        expect(bloc.state.canSave, isTrue);
        verifyNever(() => loadLastPaymentMethod());
      });
    });

    test('has no description and loads no favorites', () async {
      await openPayment();

      expect(bloc.state.kind, RecordKind.theyPaidMe);
      expect(bloc.state.description, isNull);
      expect(bloc.state.showsStar, isFalse);
      verifyNever(() => loadFavoriteDebts(any()));
      verifyNever(() => loadFavoriteCredits(any()));
    });

    group('the balance preview', () {
      test('takes the payment from what the person owes', () async {
        await openPayment(cents: 5000);

        expect(
          bloc.state.balancePreview,
          const BalancePreview(
            now: Money(cents: 9500),
            after: Money(cents: 4500),
          ),
        );
        expect(bloc.state.paysWholeBalance, isFalse);
      });

      test('paying the whole balance settles it: "Saldo inteiro"', () async {
        await openPayment();

        expect(bloc.state.balancePreview?.after, Money.zero);
        expect(bloc.state.paysWholeBalance, isTrue);
      });

      test(
        'an edit that still pays the whole balance is "Saldo inteiro"',
        () async {
          await openPaymentEdit();

          expect(
            bloc.state.balancePreview,
            const BalancePreview(now: Money.zero, after: Money.zero),
          );
          expect(bloc.state.paysWholeBalance, isTrue);
        },
      );

      test('a debt that settles the balance is not "Saldo inteiro"', () async {
        await openStep(
          debtor: person(3, 'Bia', cents: 3000),
          recordDraft: draft(cents: 3000, oweType: OweType.credit),
        );

        expect(bloc.state.paysWholeBalance, isFalse);
      });
    });

    test('a new amount and person from the first step keep the method and '
        'the date', () async {
      await openPayment();
      await selectDate(RecordDateOption.yesterday);
      final bia = person(3, 'Bia', cents: 3000);

      await send(
        RecordReviewStepValueChanged(
          result: RecordValueStepResult(
            kind: RecordKind.theyPaidMe,
            debtor: bia,
            amount: const Money(cents: 3000),
          ),
        ),
      );

      expect(bloc.state.debtor, bia);
      expect(bloc.state.amount, const Money(cents: 3000));
      expect(bloc.state.paymentMethod, PaymentMethod.cash);
      expect(bloc.state.date, yesterday);
      expect(bloc.state.paysWholeBalance, isTrue);
      verifyNever(() => loadFavoriteDebts(any()));
    });

    test('a debt from the first step can\'t replace a payment', () async {
      await openPayment();

      await send(
        RecordReviewStepValueChanged(
          result: RecordValueStepResult(
            kind: RecordKind.theyOweMe,
            debtor: ana,
            amount: const Money(cents: 3000),
          ),
        ),
      );

      expect(bloc.state.kind, RecordKind.theyPaidMe);
      expect(bloc.state.amount, const Money(cents: 9500));
    });

    test('saving adds the payment and hands back the new balance', () async {
      final settledAna = person(1, 'Ana Paula');
      stubAdd(() async => Right(settledAna));
      await openPayment();

      await save();

      final record =
          verify(
                () => addRecord(
                  monetaryRecord: captureAny(named: 'monetaryRecord'),
                  recordDebtor: ana,
                ),
              ).captured.single
              as PaymentRecord;
      expect(
        record,
        PaymentRecord(
          id: null,
          amount: RecordAmount.create(const Money(cents: 9500)).asRight(),
          date: now,
          paymentMethod: PaymentMethod.cash,
        ),
      );
      expect(
        bloc.state.result,
        RecordAdded(record: record.withId(newRecordId), debtor: settledAna),
      );
    });

    test('saving an edit saves over the payment, keeping its id', () async {
      final updatedAna = person(1, 'Ana Paula', cents: 1500);
      stubEdit(() async => Right(updatedAna));
      await openPaymentEdit(
        recordDraft: PaymentRecordDraft.fromEntity(pixPayment)
            .copyWith(amount: const Money(cents: 8000)),
      );
      await send(
        const RecordReviewStepPaymentMethodSelected(method: PaymentMethod.cash),
      );
      await selectDate(RecordDateOption.yesterday);

      await save();

      final captured = verify(
        () => editRecord(
          newMonetaryRecord: captureAny(named: 'newMonetaryRecord'),
          oldMonetaryRecord: captureAny(named: 'oldMonetaryRecord'),
          recordDebtor: any(named: 'recordDebtor'),
        ),
      ).captured;
      final expected = PaymentRecord(
        id: 8,
        amount: RecordAmount.create(const Money(cents: 8000)).asRight(),
        date: yesterday,
        paymentMethod: PaymentMethod.cash,
      );
      expect(captured, [expected, pixPayment]);
      expect(
        bloc.state.result,
        RecordEdited(
          record: expected,
          previous: pixPayment,
          debtor: updatedAna,
        ),
      );
      verifyNever(
        () => addRecord(
          monetaryRecord: any(named: 'monetaryRecord'),
          recordDebtor: any(named: 'recordDebtor'),
        ),
      );
    });
  });

  group('"Repetir" (AnotarRepeticao, AnotarResumoRepete)', () {
    final updatedAna = person(1, 'Ana Paula', cents: 12700);

    Future<void> chooseRepetition(RecordRepetition repetition) =>
        send(RecordReviewStepRepetitionChosen(repetition: repetition));

    void stubAddRecurrence(Future<Either<Failure, Debtor>> Function() answer) {
      when(
        () => addRecurrence(
          firstRecord: any(named: 'firstRecord'),
          recordDebtor: any(named: 'recordDebtor'),
          occurrences: any(named: 'occurrences'),
          today: any(named: 'today'),
        ),
      ).thenAnswer((_) => answer());
    }

    test('a new record starts on "Não repete"', () async {
      await openStep();

      expect(bloc.state.canRepeat, isTrue);
      expect(bloc.state.repetition, const NoRepetition());
      expect(bloc.state.repeats, isFalse);
      expect(bloc.state.recurrence, isNull);
    });

    test('the sheet\'s choice is kept, and repeats on the day of the '
        'record\'s date', () async {
      await openStep();

      await chooseRepetition(const MonthlyRepetition(months: 10));

      expect(bloc.state.repetition, const MonthlyRepetition(months: 10));
      expect(bloc.state.repeats, isTrue);
      final rule = bloc.state.recurrence!.rule;
      expect(rule.dayOfMonth, 13);
      expect(rule.occurrences, 10);
      expect(rule.lastPeriod, YearMonth(2027, 9));
    });

    test('"Não repetir" turns it off again', () async {
      await openStep();
      await chooseRepetition(const MonthlyRepetition());

      await chooseRepetition(const NoRepetition());

      expect(bloc.state.repeats, isFalse);
    });

    test('a new "Eu devo" repeats too', () async {
      await openStep(recordDraft: draft(oweType: OweType.credit));

      await chooseRepetition(const MonthlyRepetition());

      expect(bloc.state.repeats, isTrue);
    });

    test('a saved record does not repeat', () async {
      await openEdit();

      await chooseRepetition(const MonthlyRepetition());

      expect(bloc.state.canRepeat, isFalse);
      expect(bloc.state.repetition, const NoRepetition());
    });

    test('a payment does not repeat', () async {
      await openStep(
        recordDraft: PaymentRecordDraft(amount: const Money(cents: 9500)),
      );

      await chooseRepetition(const MonthlyRepetition());

      expect(bloc.state.canRepeat, isFalse);
      expect(bloc.state.repetition, const NoRepetition());
    });

    group('the balance', () {
      test('a record of today counts once', () async {
        await openStep();
        await chooseRepetition(const MonthlyRepetition(months: 10));

        expect(bloc.state.recordsCreatedNow, 1);
        expect(
          bloc.state.balancePreview,
          const BalancePreview(
            now: Money(cents: 9500),
            after: Money(cents: 12700),
          ),
        );
      });

      test('a record dated in October counts October to December, all '
          'created now', () async {
        await openStep();
        await pickDate(DateTime(2026, 10, 10));
        await chooseRepetition(const MonthlyRepetition());

        expect(bloc.state.recordsCreatedNow, 3);
        expect(
          bloc.state.balancePreview,
          const BalancePreview(
            now: Money(cents: 9500),
            after: Money(cents: 9500 + 3 * 3200),
          ),
        );
      });

      test('without repeating, a past record counts once', () async {
        await openStep();
        await pickDate(DateTime(2026, 10, 10));

        expect(bloc.state.recordsCreatedNow, 1);
        expect(bloc.state.balancePreview?.after, const Money(cents: 12700));
      });
    });

    group('saving', () {
      test('without a rule, it saves the record once, as before', () async {
        stubAdd(() async => Right(updatedAna));
        await openStep();

        await save();

        expect(savedRecord().recurrenceId, isNull);
        verifyNever(
          () => addRecurrence(
            firstRecord: any(named: 'firstRecord'),
            recordDebtor: any(named: 'recordDebtor'),
            occurrences: any(named: 'occurrences'),
            today: any(named: 'today'),
          ),
        );
        expect(bloc.state.saveStatus, FormStatus.success);
      });

      test('with "por 10 meses", it starts the recurrence with the record as '
          'its first', () async {
        stubAddRecurrence(() async => Right(updatedAna));
        await openStep();
        await chooseRepetition(const MonthlyRepetition(months: 10));

        await save();

        final first =
            verify(
                  () => addRecurrence(
                    firstRecord: captureAny(named: 'firstRecord'),
                    recordDebtor: ana,
                    occurrences: 10,
                    today: now,
                  ),
                ).captured.single
                as OweRecord;
        expect(first.amount.value, const Money(cents: 3200));
        expect(first.description, 'Almoço');
        expect(first.date, now);
        verifyNever(
          () => addRecord(
            monetaryRecord: any(named: 'monetaryRecord'),
            recordDebtor: any(named: 'recordDebtor'),
          ),
        );
        expect(bloc.state.saveStatus, FormStatus.success);
        // Confirmed without "Desfazer": the result says a recurrence started.
        expect(
          bloc.state.result,
          RecurrenceStarted(record: first, debtor: updatedAna),
        );
      });

      test('with no end, it passes no limit', () async {
        stubAddRecurrence(() async => Right(updatedAna));
        await openStep();
        await chooseRepetition(const MonthlyRepetition());

        await save();

        verify(
          () => addRecurrence(
            firstRecord: any(named: 'firstRecord'),
            recordDebtor: ana,
            occurrences: null,
            today: now,
          ),
        ).called(1);
      });

      test('a failure is reported and the user can try again', () async {
        stubAddRecurrence(() async => const Left(DefaultFailure('db')));
        await openStep();
        await chooseRepetition(const MonthlyRepetition());

        await save();

        expect(bloc.state.saveStatus, FormStatus.error);
        expect(bloc.state.isSaving, isFalse);
      });
    });
  });

  group('a record a recurrence created (EditarOcorrencia)', () {
    final streaming = RecurringOweRecord.create(
      id: 3,
      debtorId: 1,
      oweType: OweType.debt,
      amount: RecordAmount.create(const Money(cents: 1500)).asRight(),
      description: 'Streaming',
      rule: RecurrenceRule.create(
        startDate: DateTime(2026, 10, 10),
        dayOfMonth: 10,
        occurrences: null,
      ).asRight(),
      lastGeneratedPeriod: YearMonth(2026, 12),
    ).asRight();
    final renamed = streaming
        .edit(
          amount: streaming.amount,
          description: 'Netflix',
          dayOfMonth: 12,
          occurrences: null,
        )
        .asRight();

    test('keeps its recurrence, and can\'t repeat', () async {
      await openStep(
        recordDraft: OweRecordDraft.fromEntity(cinema),
        recordToEdit: cinema,
        sourceRecurrence: streaming,
      );

      expect(bloc.state.setup.sourceRecurrence, streaming);
      expect(bloc.state.canRepeat, isFalse);
    });

    test('the recurrence edited from the note replaces it', () async {
      await openStep(
        recordDraft: OweRecordDraft.fromEntity(cinema),
        recordToEdit: cinema,
        sourceRecurrence: streaming,
      );

      await send(RecordReviewStepSourceRecurrenceEdited(recurrence: renamed));

      expect(bloc.state.setup.sourceRecurrence, renamed);
      // The record being edited stays as it was.
      expect(bloc.state.setup.recordToEdit, cinema);
    });

    test('ignored for a record of no recurrence', () async {
      await openEdit();

      await send(RecordReviewStepSourceRecurrenceEdited(recurrence: renamed));

      expect(bloc.state.setup.sourceRecurrence, isNull);
    });
  });
}
