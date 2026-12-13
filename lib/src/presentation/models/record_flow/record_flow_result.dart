import 'package:equatable/equatable.dart';
import 'package:owe_me/src/core/presentation/formatters/money_formatter.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/entities/monetary_record.dart';

/// What the record flow saved, handed back to the screen that started it
/// once the flow has closed.
///
/// The caller refreshes from [debtor]. The confirmation's "Desfazer" and the
/// Home row highlight (#61) build on [record] and [debtor].
final class RecordFlowResult extends Equatable {
  /// The record as saved. A new record has no id yet: the repository doesn't
  /// return the inserted one until #61.
  final MonetaryRecord record;

  /// The record's person, with their new balance.
  final Debtor debtor;

  /// Whether [record] was a saved record edited, rather than a new one.
  final bool wasEdited;

  const RecordFlowResult({
    required this.record,
    required this.debtor,
    this.wasEdited = false,
  });

  /// The snackbar that confirms the save: "Anotado: Almoço, R$ 32,00 para
  /// Ana Paula" (`HomeConfirmado`), without the description when there is
  /// none. An edit reads "Anotação salva: Almoço, R$ 32,00", in the words of
  /// `RegistroExcluido`.
  ///
  /// A payment reads "Anotado: pagamento de R$ 95,00 de Ana Paula", or
  /// "Anotação salva: pagamento de R$ 95,00".
  String get confirmation {
    final amount = MoneyFormatter.toStringCurrency(record.amount.value);
    final what = switch (record) {
      OweRecord(:final description?) when description.trim().isNotEmpty =>
        '${description.trim()}, $amount',
      OweRecord() => amount,
      PaymentRecord() => 'pagamento de $amount',
    };
    if (wasEdited) return 'Anotação salva: $what';
    return switch (record) {
      OweRecord() => 'Anotado: $what para ${debtor.nickname}',
      PaymentRecord() => 'Anotado: $what de ${debtor.nickname}',
    };
  }

  @override
  List<Object?> get props => [record, debtor, wasEdited];
}
