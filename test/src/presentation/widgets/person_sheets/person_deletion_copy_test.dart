import 'package:flutter_test/flutter_test.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';
import 'package:owe_me/src/presentation/widgets/person_sheets/person_deletion_copy.dart';

void main() {
  // The formatter separates "R$" from the digits with a no-break space.
  const nbsp = ' ';

  group('sheetNote', () {
    test('names how many records go with the person, and the balance', () {
      expect(
        PersonDeletionCopy.sheetNote(
          recordCount: 16,
          balance: const Money(cents: 9500),
        ),
        'Apaga também as 16 anotações e o saldo.',
      );
    });

    test('uses the singular for one record', () {
      expect(
        PersonDeletionCopy.sheetNote(
          recordCount: 1,
          balance: const Money(cents: -8000),
        ),
        'Apaga também 1 anotação e o saldo.',
      );
    });

    test('leaves the balance out when the person is settled', () {
      expect(
        PersonDeletionCopy.sheetNote(recordCount: 3, balance: Money.zero),
        'Apaga também as 3 anotações.',
      );
    });

    test('has no note when the person has no records', () {
      expect(
        PersonDeletionCopy.sheetNote(recordCount: 0, balance: Money.zero),
        isNull,
      );
    });

    test('speaks of the records in general while their count is unknown', () {
      expect(
        PersonDeletionCopy.sheetNote(
          recordCount: null,
          balance: const Money(cents: 9500),
        ),
        'Apaga também as anotações e o saldo.',
      );
    });
  });

  group('dialogMessage', () {
    test('says how many records and which balance to receive go away', () {
      expect(
        PersonDeletionCopy.dialogMessage(
          recordCount: 16,
          balance: const Money(cents: 9500),
        ),
        'Também serão apagadas as 16 anotações e o saldo de '
        'R\$${nbsp}95,00 a receber. Não dá para desfazer.',
      );
    });

    test('calls a negative balance one to pay, without the sign', () {
      expect(
        PersonDeletionCopy.dialogMessage(
          recordCount: 2,
          balance: const Money(cents: -8000),
        ),
        'Também serão apagadas as 2 anotações e o saldo de '
        'R\$${nbsp}80,00 a pagar. Não dá para desfazer.',
      );
    });

    test('uses the singular for one record', () {
      expect(
        PersonDeletionCopy.dialogMessage(
          recordCount: 1,
          balance: const Money(cents: 9500),
        ),
        'Também será apagada 1 anotação e o saldo de '
        'R\$${nbsp}95,00 a receber. Não dá para desfazer.',
      );
    });

    test('leaves the balance out when the person is settled', () {
      expect(
        PersonDeletionCopy.dialogMessage(recordCount: 4, balance: Money.zero),
        'Também serão apagadas as 4 anotações. Não dá para desfazer.',
      );
    });

    test('only warns that it cannot be undone when there is nothing else to delete', () {
      expect(
        PersonDeletionCopy.dialogMessage(recordCount: 0, balance: Money.zero),
        'Não dá para desfazer.',
      );
    });

    test('speaks of the records in general while their count is unknown', () {
      expect(
        PersonDeletionCopy.dialogMessage(
          recordCount: null,
          balance: const Money(cents: 9500),
        ),
        'Também serão apagadas as anotações e o saldo de '
        'R\$${nbsp}95,00 a receber. Não dá para desfazer.',
      );
    });
  });
}
