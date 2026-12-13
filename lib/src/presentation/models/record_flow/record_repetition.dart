import 'package:equatable/equatable.dart';

/// How a new debt or credit repeats, as chosen in the "Repetir" sheet of the
/// review (`AnotarRepeticao`, `docs/design/proposta.md` §3.7 C): not at all,
/// or every month on the record's day.
sealed class RecordRepetition extends Equatable {
  const RecordRepetition();

  @override
  List<Object?> get props => [];
}

/// "Não repetir": the record is saved once, as any other.
final class NoRepetition extends RecordRepetition {
  const NoRepetition();
}

/// "Todo mês": the record is the first of a recurrence.
final class MonthlyRepetition extends RecordRepetition {
  /// How many records in total, this one included ("por 10 meses"); null
  /// for "sem data para acabar".
  final int? months;

  const MonthlyRepetition({this.months});

  @override
  List<Object?> get props => [months];
}
