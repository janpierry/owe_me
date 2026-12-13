import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:owe_me/src/app/recurring_records_scheduler.dart';
import 'package:owe_me/src/core/error/failures/failures.dart';
import 'package:owe_me/src/domain/use_cases/recurring_owe_record/generate_due_recurring_records.dart';
import 'package:owe_me/src/presentation/notifiers/generated_records_notifier.dart';

class MockGenerateDueRecurringRecords extends Mock
    implements GenerateDueRecurringRecords {}

void main() {
  late MockGenerateDueRecurringRecords mockGenerate;
  late GeneratedRecordsNotifier notifier;
  late List<int> reported;
  late StreamSubscription<int> reports;
  late DateTime now;

  setUpAll(() {
    registerFallbackValue(DateTime(2000));
  });

  setUp(() {
    mockGenerate = MockGenerateDueRecurringRecords();
    notifier = GeneratedRecordsNotifier();
    reported = [];
    reports = notifier.stream.listen(reported.add);
    now = DateTime(2026, 12, 13, 9);
    when(() => mockGenerate(today: any(named: 'today')))
        .thenAnswer((_) async => const Right(0));
  });

  tearDown(() async {
    await reports.cancel();
    await notifier.dispose();
  });

  Future<void> pumpScheduler(WidgetTester tester) async {
    // A known starting point: the app in the foreground.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpWidget(
      RecurringRecordsScheduler(
        generateDueRecurringRecords: mockGenerate,
        notifier: notifier,
        clock: () => now,
        child: const Text('home', textDirection: TextDirection.ltr),
      ),
    );
  }

  void goToBackground(WidgetTester tester) {
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
  }

  void comeBack(WidgetTester tester) {
    for (final state in [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
  }

  void goToBackgroundAndBack(WidgetTester tester) {
    goToBackground(tester);
    comeBack(tester);
  }

  testWidgets('It shows its child', (tester) async {
    await pumpScheduler(tester);

    expect(find.text('home'), findsOneWidget);
  });

  testWidgets('It generates due records when the app starts', (tester) async {
    await pumpScheduler(tester);

    verify(() => mockGenerate(today: DateTime(2026, 12, 13, 9))).called(1);
  });

  testWidgets('It generates again, with the new date, on resume', (
    tester,
  ) async {
    await pumpScheduler(tester);
    clearInteractions(mockGenerate);

    now = DateTime(2027, 1, 10, 8);
    goToBackgroundAndBack(tester);
    await tester.pump();

    verify(() => mockGenerate(today: DateTime(2027, 1, 10, 8))).called(1);
  });

  testWidgets('Going to the background alone does not generate', (
    tester,
  ) async {
    await pumpScheduler(tester);
    clearInteractions(mockGenerate);

    goToBackground(tester);
    await tester.pump();

    verifyNever(() => mockGenerate(today: any(named: 'today')));
    comeBack(tester); // leave the app in the foreground
  });

  testWidgets(
    'A resume while a run is in progress does not start a second one',
    (tester) async {
      final firstRun = Completer<Either<Failure, int>>();
      when(() => mockGenerate(today: any(named: 'today')))
          .thenAnswer((_) => firstRun.future);
      await pumpScheduler(tester);

      goToBackgroundAndBack(tester);
      await tester.pump();
      verify(() => mockGenerate(today: any(named: 'today'))).called(1);

      firstRun.complete(const Right(2));
      await tester.pump();
      when(() => mockGenerate(today: any(named: 'today')))
          .thenAnswer((_) async => const Right(0));
      goToBackgroundAndBack(tester);
      await tester.pump();

      verify(() => mockGenerate(today: any(named: 'today'))).called(1);
    },
  );

  testWidgets('A failed run is retried on the next resume', (tester) async {
    when(() => mockGenerate(today: any(named: 'today')))
        .thenAnswer((_) async => const Left(DefaultFailure('db locked')));
    await pumpScheduler(tester);
    await tester.pump();

    goToBackgroundAndBack(tester);
    await tester.pump();

    verify(() => mockGenerate(today: any(named: 'today'))).called(2);
  });

  testWidgets('After it is removed, a resume does not generate', (
    tester,
  ) async {
    await pumpScheduler(tester);
    await tester.pumpWidget(const SizedBox());
    clearInteractions(mockGenerate);

    goToBackgroundAndBack(tester);
    await tester.pump();

    verifyNever(() => mockGenerate(today: any(named: 'today')));
  });

  group('the screens already open hear of a run', () {
    testWidgets('A run that created records reports how many', (tester) async {
      when(() => mockGenerate(today: any(named: 'today')))
          .thenAnswer((_) async => const Right(3));

      await pumpScheduler(tester);
      await tester.pump();

      expect(reported, [3]);
    });

    testWidgets('A run that created nothing reports nothing', (tester) async {
      await pumpScheduler(tester);
      await tester.pump();

      expect(reported, isEmpty);
    });

    testWidgets('A failed run reports nothing', (tester) async {
      when(() => mockGenerate(today: any(named: 'today')))
          .thenAnswer((_) async => const Left(DefaultFailure('db locked')));

      await pumpScheduler(tester);
      await tester.pump();

      expect(reported, isEmpty);
    });

    testWidgets('A resume that creates records reports them too', (
      tester,
    ) async {
      await pumpScheduler(tester);
      await tester.pump();
      when(() => mockGenerate(today: any(named: 'today')))
          .thenAnswer((_) async => const Right(1));

      goToBackgroundAndBack(tester);
      await tester.pump();

      expect(reported, [1]);
    });
  });
}
