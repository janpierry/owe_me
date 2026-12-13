import 'package:owe_me/src/presentation/models/enums/record_kind.dart';

/// The named steps of the record flow, as the step indicator shows them:
/// ① Valor — ② Descrição — ③ Confira (`docs/design/proposta.md` §3.3).
enum RecordStep {
  /// Type, amount and person.
  value(label: 'Valor'),

  /// The description, with the favorites.
  description(label: 'Descrição'),

  /// The summary, before saving.
  review(label: 'Confira');

  /// pt-BR name of the step in the indicator.
  final String label;

  const RecordStep({required this.label});

  /// The steps a record of [kind] goes through. Payments skip the
  /// description, so they have only Valor and Confira.
  static List<RecordStep> stepsFor(RecordKind kind) => kind.isPayment
      ? const [value, review]
      : const [value, description, review];
}
