import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';
import 'package:owe_me/src/presentation/notifiers/generated_records_notifier.dart';

/// The snackbar after a run created [count] recurring records: "3 anotações
/// repetidas foram criadas" (`docs/design/proposta.md` §3.7 C).
String generatedRecordsMessage(int count) => count == 1
    ? '1 anotação repetida foi criada'
    : '$count anotações repetidas foram criadas';

/// Calls [onGenerated] with the count each time recurring records are
/// created in the background, on start or when the app comes back
/// (`docs/design/proposta.md` §3.7 C).
///
/// A screen showing balances reloads there: what it loaded before no longer
/// matches the database (Home, the person page).
class GeneratedRecordsListener extends StatefulWidget {
  final ValueChanged<int> onGenerated;
  final Widget child;

  /// Defaults to the one registered in get_it.
  final GeneratedRecordsNotifier? notifier;

  const GeneratedRecordsListener({
    super.key,
    required this.onGenerated,
    required this.child,
    this.notifier,
  });

  @override
  State<GeneratedRecordsListener> createState() =>
      _GeneratedRecordsListenerState();
}

class _GeneratedRecordsListenerState extends State<GeneratedRecordsListener> {
  late final StreamSubscription<int> _subscription;

  @override
  void initState() {
    super.initState();
    final notifier =
        widget.notifier ?? GetIt.instance<GeneratedRecordsNotifier>();
    // Reads the callback when the event comes, so a rebuilt widget's one
    // is used.
    _subscription = notifier.stream.listen(
      (count) => widget.onGenerated(count),
    );
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
