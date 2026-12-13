import 'package:flutter_test/flutter_test.dart';
import 'package:owe_me/src/presentation/notifiers/generated_records_notifier.dart';

void main() {
  late GeneratedRecordsNotifier notifier;
  late List<int> heard;

  setUp(() {
    notifier = GeneratedRecordsNotifier();
    heard = [];
    notifier.stream.listen(heard.add);
  });

  tearDown(() => notifier.dispose());

  test('Every screen listening hears how many records a run created', () async {
    final alsoHeard = <int>[];
    notifier.stream.listen(alsoHeard.add);

    notifier.notify(3);
    await pumpEventQueue();

    expect(heard, [3]);
    expect(alsoHeard, [3]);
  });

  test('A run that created nothing is not passed on', () async {
    notifier.notify(0);
    await pumpEventQueue();

    expect(heard, isEmpty);
  });

  test('After it is disposed, a run is ignored', () async {
    await notifier.dispose();

    notifier.notify(2);
    await pumpEventQueue();

    expect(heard, isEmpty);
  });
}
