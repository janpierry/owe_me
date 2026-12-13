import 'package:owe_me/src/core/presentation/formatters/money_formatter.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';

/// The pt-BR text that warns what goes away with a person: their records and
/// their balance (`EditarPessoa`, `ExcluirPessoa`).
///
/// [recordCount] is null while it is unknown (still loading, or it could not
/// be read); the text then speaks of the records in general. Recurring
/// records don't exist yet (#67), so the text doesn't mention them.
abstract final class PersonDeletionCopy {
  /// The note under `Excluir <apelido>` in the edit sheet, or null when there
  /// is nothing besides the person to delete.
  static String? sheetNote({
    required int? recordCount,
    required Money balance,
  }) {
    final records = _records(recordCount);
    if (records == null) return null;
    final balancePart = balance == Money.zero ? '' : ' e o saldo';
    return 'Apaga também $records$balancePart.';
  }

  /// The message of the delete confirmation dialog.
  static String dialogMessage({
    required int? recordCount,
    required Money balance,
  }) {
    const cannotUndo = 'Não dá para desfazer.';
    final records = _records(recordCount);
    final balancePart = _balance(balance);

    final String deleted;
    if (records != null) {
      // The verb agrees with the first item, as in "serão apagadas as 16
      // anotações e o saldo".
      final verb = recordCount == 1 ? 'será apagada' : 'serão apagadas';
      deleted = balancePart == null
          ? '$verb $records'
          : '$verb $records e $balancePart';
    } else if (balancePart != null) {
      deleted = 'será apagado $balancePart';
    } else {
      return cannotUndo;
    }
    return 'Também $deleted. $cannotUndo';
  }

  /// "as 16 anotações", "1 anotação", "as anotações" (count unknown), or null
  /// when there are none.
  static String? _records(int? count) {
    return switch (count) {
      null => 'as anotações',
      0 => null,
      1 => '1 anotação',
      _ => 'as $count anotações',
    };
  }

  /// "o saldo de R$ 95,00 a receber" or "… a pagar", or null when settled.
  static String? _balance(Money balance) {
    if (balance == Money.zero) return null;
    final amount = MoneyFormatter.toStringCurrency(
      Money(cents: balance.cents.abs()),
    );
    final direction = balance > Money.zero ? 'a receber' : 'a pagar';
    return 'o saldo de $amount $direction';
  }
}
