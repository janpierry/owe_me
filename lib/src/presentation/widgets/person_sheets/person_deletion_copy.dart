import 'package:owe_me/src/core/presentation/formatters/money_formatter.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';

/// The pt-BR text that warns what goes away with a person: their records,
/// their recurrences and their balance (`EditarPessoa`, `ExcluirPessoa`).
///
/// A null count is unknown (still loading, or it could not be read): the
/// text then names that kind in general ("as anotações"), so it never
/// promises less than what is deleted.
abstract final class PersonDeletionCopy {
  /// The note under `Excluir <apelido>` in the edit sheet, such as "Apaga
  /// também as 16 anotações, as repetições e o saldo.", or null when there is
  /// nothing besides the person to delete.
  static String? sheetNote({
    required int? recordCount,
    required int? recurrenceCount,
    required Money balance,
  }) {
    final parts = [
      ?_records(recordCount)?.text,
      // The sheet doesn't count recurrences; the dialog does.
      if (recurrenceCount != 0) 'as repetições',
      if (balance != Money.zero) 'o saldo',
    ];
    if (parts.isEmpty) return null;
    return 'Apaga também ${_list(parts)}.';
  }

  /// The message of the delete confirmation dialog, such as "Também serão
  /// apagadas as 16 anotações, as 2 repetições e o saldo de R$ 95,00 a
  /// receber. Não dá para desfazer."
  static String dialogMessage({
    required int? recordCount,
    required int? recurrenceCount,
    required Money balance,
  }) {
    const cannotUndo = 'Não dá para desfazer.';
    final parts = [
      ?_records(recordCount),
      ?_recurrences(recurrenceCount),
      ?_balance(balance),
    ];
    if (parts.isEmpty) return cannotUndo;
    // The verb agrees with the first item, as in "serão apagadas as 16
    // anotações, as 2 repetições e o saldo".
    final verb = parts.first.verb;
    final items = _list([for (final part in parts) part.text]);
    return 'Também $verb $items. $cannotUndo';
  }

  static _Part? _records(int? count) {
    return switch (count) {
      null => const _Part('as anotações', 'serão apagadas'),
      0 => null,
      1 => const _Part('1 anotação', 'será apagada'),
      _ => _Part('as $count anotações', 'serão apagadas'),
    };
  }

  static _Part? _recurrences(int? count) {
    return switch (count) {
      null => const _Part('as repetições', 'serão apagadas'),
      0 => null,
      1 => const _Part('1 repetição', 'será apagada'),
      _ => _Part('as $count repetições', 'serão apagadas'),
    };
  }

  /// "o saldo de R$ 95,00 a receber" or "… a pagar", or null when settled.
  static _Part? _balance(Money balance) {
    if (balance == Money.zero) return null;
    final amount = MoneyFormatter.toStringCurrency(
      Money(cents: balance.cents.abs()),
    );
    final direction = balance > Money.zero ? 'a receber' : 'a pagar';
    return _Part('o saldo de $amount $direction', 'será apagado');
  }

  /// "a", "a e b", "a, b e c".
  static String _list(List<String> items) {
    if (items.length == 1) return items.single;
    final allButLast = items.sublist(0, items.length - 1).join(', ');
    return '$allButLast e ${items.last}';
  }
}

/// One thing deleted with the person, and the verb when it comes first.
class _Part {
  final String text;
  final String verb;

  const _Part(this.text, this.verb);
}
