import 'package:owe_me/src/core/error/failures/failures.dart';

/// Signals that a [Debtor] would be in an invalid state. Carries the underlying
/// rule failure as [cause] (diagnostic, like an exception's cause chain).
class DebtorValidationFailure extends Failure {
  DebtorValidationFailure(Failure cause) : super(cause.message, cause: cause);
}

/// Signals that another person already has this nickname, compared ignoring
/// case and surrounding spaces (`Debtor.nicknamesMatch`), so two people can't
/// be told apart only by how their name is written (#44).
///
/// It comes from the add and edit use cases, not from `NicknameRules`: the
/// rules are pure, and this check needs the saved people.
class DebtorNicknameAlreadyExistsFailure extends Failure {
  const DebtorNicknameAlreadyExistsFailure()
    : super('Another debtor already has this nickname.');
}
