import 'package:equatable/equatable.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/entities/monetary_record.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';

/// The "Saldo com …" panel of the record flow's review: the person's
/// balance now and after saving (`docs/design/proposta.md` §3.4, point 3).
final class BalancePreview extends Equatable {
  /// The balance before saving: positive when the person owes you.
  final Money now;

  /// The balance once the record is saved.
  final Money after;

  const BalancePreview({required this.now, required this.after});

  /// The preview of saving [record] for [debtor]. When it replaces
  /// [recordToEdit], the old one's amount comes out of the balance first, as
  /// the edit use case does; otherwise the record is added
  /// (`Debtor.withMonetaryRecordAdded`). Null if the domain refuses the
  /// change.
  static BalancePreview? of({
    required Debtor debtor,
    required MonetaryRecord record,
    MonetaryRecord? recordToEdit,
  }) {
    final updated = recordToEdit == null
        ? debtor.withMonetaryRecordAdded(record)
        : debtor.withMonetaryRecordEdited(
            newRecord: record,
            oldRecord: recordToEdit,
          );
    return updated.fold(
      (failure) => null,
      (updated) =>
          BalancePreview(now: debtor.totalDebt, after: updated.totalDebt),
    );
  }

  @override
  List<Object?> get props => [now, after];
}
