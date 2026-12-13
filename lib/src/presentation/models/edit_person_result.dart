import 'package:owe_me/src/domain/entities/debtor.dart';

/// How the "Editar pessoa" sheet closed, when it changed something. The
/// sheet closes with null when the user leaves without changes.
sealed class EditPersonResult {
  const EditPersonResult();
}

/// The person was saved with a new nickname.
final class PersonRenamed extends EditPersonResult {
  final Debtor person;

  const PersonRenamed(this.person);
}

/// The person was deleted, with their records.
final class PersonDeleted extends EditPersonResult {
  const PersonDeleted();
}
