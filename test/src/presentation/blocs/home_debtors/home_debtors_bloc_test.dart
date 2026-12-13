import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:owe_me/src/core/presentation/extensions/dartz_extensions.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/use_cases/debtor/load_debtors.dart';
import 'package:owe_me/src/presentation/blocs/home_debtors/home_debtors_bloc.dart';

class MockLoadDebtors extends Mock implements LoadDebtors {}

void main() {
  final ana = Debtor.create(id: 1, nickname: 'Ana').asRight();
  final julia = Debtor.create(id: 2, nickname: 'Júlia').asRight();

  late MockLoadDebtors loadDebtors;
  late HomeDebtorsBloc bloc;

  setUp(() {
    loadDebtors = MockLoadDebtors();
    when(() => loadDebtors()).thenAnswer((_) async => Right([ana]));
    bloc = HomeDebtorsBloc(loadDebtors: loadDebtors);
  });

  tearDown(() => bloc.close());

  group('HomeDebtorAdded', () {
    test('When a person is added from the sheet, it lists them last without loading again', () async {
      bloc.add(HomeLoadDebtorsRequested());
      await pumpEventQueue();

      final states = expectLater(
        bloc.stream,
        emits(HomeDebtorsLoaded(debtors: [ana, julia])),
      );
      bloc.add(HomeDebtorAdded(debtor: julia));

      await states;
      verify(() => loadDebtors()).called(1);
    });

    test('When a person is added to an empty Home, it lists them', () async {
      when(() => loadDebtors()).thenAnswer((_) async => const Right([]));
      bloc.add(HomeLoadDebtorsRequested());
      await pumpEventQueue();

      final states = expectLater(
        bloc.stream,
        emits(HomeDebtorsLoaded(debtors: [julia])),
      );
      bloc.add(HomeDebtorAdded(debtor: julia));

      await states;
    });
  });
}
