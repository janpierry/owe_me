import 'package:owe_me/src/core/error/failures/failures.dart';

/// Signals that a [RecurringOweRecord] would be in an invalid state. Carries
/// the underlying rule failure as [cause] (diagnostic, like an exception's
/// cause chain).
class RecurringOweRecordValidationFailure extends Failure {
  RecurringOweRecordValidationFailure(Failure cause)
    : super(cause.message, cause: cause);
}

/// The recurrence was already ended, so it can't be edited or ended again.
class RecurringOweRecordAlreadyEndedFailure extends Failure {
  const RecurringOweRecordAlreadyEndedFailure()
    : super('Recurring record has already ended.');
}

class RecurringOweRecordIdNotFoundFailure extends Failure {
  const RecurringOweRecordIdNotFoundFailure([
    super.message = 'Recurring record ID not found',
  ]);
}
