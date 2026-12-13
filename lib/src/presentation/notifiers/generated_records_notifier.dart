import 'dart:async';

/// Tells the open screens that recurring records were just created in the
/// background, so they show the new balances instead of the ones they
/// loaded before.
///
/// `RecurringRecordsScheduler` reports each run here; Home and the person
/// page hear of it through `GeneratedRecordsListener` and reload. One for the
/// whole app, registered in get_it.
class GeneratedRecordsNotifier {
  final StreamController<int> _controller = StreamController<int>.broadcast();

  /// How many records each run created, for the runs that created some.
  Stream<int> get stream => _controller.stream;

  /// Reports a run that created [count] records. A run that created none
  /// changed nothing on screen, so it isn't passed on.
  void notify(int count) {
    if (count <= 0 || _controller.isClosed) return;
    _controller.add(count);
  }

  Future<void> dispose() => _controller.close();
}
