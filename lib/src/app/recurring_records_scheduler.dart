import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';
import 'package:owe_me/src/domain/use_cases/recurring_owe_record/generate_due_recurring_records.dart';
import 'package:owe_me/src/presentation/notifiers/generated_records_notifier.dart';

/// Creates the recurring records that fell due, when the app starts and each
/// time it comes back from the background. With no server and no
/// notifications, opening the app is when a new month's records appear.
/// A run that creates records reports to [GeneratedRecordsNotifier], so the
/// screens already open reload their balances.
///
/// Renders [child] unchanged.
class RecurringRecordsScheduler extends StatefulWidget {
  const RecurringRecordsScheduler({
    super.key,
    required this.child,
    this.generateDueRecurringRecords,
    this.notifier,
    this.clock = DateTime.now,
  });

  final Widget child;

  /// Defaults to the one registered in get_it.
  final GenerateDueRecurringRecords? generateDueRecurringRecords;

  /// Defaults to the one registered in get_it.
  final GeneratedRecordsNotifier? notifier;

  /// The device's current date and time.
  final DateTime Function() clock;

  @override
  State<RecurringRecordsScheduler> createState() =>
      _RecurringRecordsSchedulerState();
}

class _RecurringRecordsSchedulerState extends State<RecurringRecordsScheduler> {
  late final GenerateDueRecurringRecords _generateDueRecurringRecords =
      widget.generateDueRecurringRecords ??
      GetIt.instance<GenerateDueRecurringRecords>();
  late final GeneratedRecordsNotifier _notifier =
      widget.notifier ?? GetIt.instance<GeneratedRecordsNotifier>();
  late final AppLifecycleListener _lifecycleListener;
  bool _isGenerating = false;

  @override
  void initState() {
    super.initState();
    _lifecycleListener = AppLifecycleListener(onResume: _generate);
    _generate();
  }

  Future<void> _generate() async {
    // A start and a resume can arrive together. The use case is idempotent,
    // so skipping the second run only saves work.
    if (_isGenerating) {
      return;
    }
    _isGenerating = true;
    try {
      // A failed run is retried on the next start or resume.
      final result = await _generateDueRecurringRecords(today: widget.clock());
      result.fold((failure) {}, _notifier.notify);
    } finally {
      _isGenerating = false;
    }
  }

  @override
  void dispose() {
    _lifecycleListener.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
