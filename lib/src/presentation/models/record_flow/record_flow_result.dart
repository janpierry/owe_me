import 'package:equatable/equatable.dart';
import 'package:owe_me/src/core/presentation/formatters/money_formatter.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/entities/monetary_record.dart';

/// What the record flow did, handed back to the screen that started it once
/// the flow has closed: a record added ([RecordAdded]) or a recurrence
/// started with it ([RecurrenceStarted]), a saved record edited
/// ([RecordEdited]) or deleted ([RecordDeleted]).
///
/// The screen refreshes from [debtor] and shows [confirmation] in a snackbar
/// whose "Desfazer" puts things back as they were (#61); a new recurrence is
/// confirmed without it.
sealed class RecordFlowResult extends Equatable {
  /// The record as the flow left it: with its id, as saved; a deleted one as
  /// it was, so "Desfazer" can put it back.
  final MonetaryRecord record;

  /// The record's person, with their new balance.
  final Debtor debtor;

  const RecordFlowResult({required this.record, required this.debtor});

  /// The snackbar that confirms what was done.
  String get confirmation;

  /// The record in a confirmation: "Almoço, R$ 32,00", or "R$ 32,00" without
  /// a description; a payment, "pagamento de R$ 95,00".
  String get _what {
    final amount = MoneyFormatter.toStringCurrency(record.amount.value);
    return switch (record) {
      OweRecord(:final description?) when description.trim().isNotEmpty =>
        '${description.trim()}, $amount',
      OweRecord() => amount,
      PaymentRecord() => 'pagamento de $amount',
    };
  }

  /// "Anotado: …" for a new record, "para" the person, or "de" them for a
  /// payment.
  String get _added => switch (record) {
    OweRecord() => 'Anotado: $_what para ${debtor.nickname}',
    PaymentRecord() => 'Anotado: $_what de ${debtor.nickname}',
  };

  @override
  List<Object?> get props => [record, debtor];
}

/// A new record was saved. [record] has the id it was saved under, so
/// "Desfazer" can delete it.
final class RecordAdded extends RecordFlowResult {
  const RecordAdded({required super.record, required super.debtor});

  /// "Anotado: Almoço, R$ 32,00 para Ana Paula" (`HomeConfirmado`); a
  /// payment, "Anotado: pagamento de R$ 95,00 de Ana Paula".
  @override
  String get confirmation => _added;
}

/// A new debt or credit was saved as the first record of a recurrence
/// ("Repetir"), with every month since when it is dated earlier. It has no
/// "Desfazer": taking it back would mean ending the recurrence and deleting
/// each record it made.
final class RecurrenceStarted extends RecordFlowResult {
  const RecurrenceStarted({required super.record, required super.debtor});

  /// As for a record added: "Anotado: Streaming, R$ 18,00 para Ana Paula".
  @override
  String get confirmation => _added;
}

/// A saved record was edited: [record] is the new version and [previous]
/// the one it replaced, which "Desfazer" saves back.
final class RecordEdited extends RecordFlowResult {
  final MonetaryRecord previous;

  const RecordEdited({
    required super.record,
    required this.previous,
    required super.debtor,
  });

  /// "Anotação salva: Almoço, R$ 32,00", in the words of `RegistroExcluido`.
  @override
  String get confirmation => 'Anotação salva: $_what';

  @override
  List<Object?> get props => [...super.props, previous];
}

/// A saved record was deleted. [record] is as it was, id and all, and
/// "Desfazer" puts it back exactly so.
final class RecordDeleted extends RecordFlowResult {
  const RecordDeleted({required super.record, required super.debtor});

  /// "Anotação excluída: Cinema, R$ 45,00" (`RegistroExcluido`).
  @override
  String get confirmation => 'Anotação excluída: $_what';
}
