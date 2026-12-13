import 'package:flutter_test/flutter_test.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';
import 'package:owe_me/src/presentation/widgets/person_sheets/person_deletion_copy.dart';

void main() {
  // The formatter separates "R$" from the digits with a no-break space.
  const nbsp = ' ';
  const toReceive = Money(cents: 9500);

  group('sheetNote', () {
    test('names the records, the recurrences and the balance, as drawn', () {
      expect(
        PersonDeletionCopy.sheetNote(
          recordCount: 16,
          recurrenceCount: 2,
          balance: toReceive,
        ),
        'Apaga também as 16 anotações, as repetições e o saldo.',
      );
    });

    test('leaves the recurrences out when the person has none', () {
      expect(
        PersonDeletionCopy.sheetNote(
          recordCount: 16,
          recurrenceCount: 0,
          balance: toReceive,
        ),
        'Apaga também as 16 anotações e o saldo.',
      );
    });

    test('uses the singular for one record', () {
      expect(
        PersonDeletionCopy.sheetNote(
          recordCount: 1,
          recurrenceCount: 0,
          balance: const Money(cents: -8000),
        ),
        'Apaga também 1 anotação e o saldo.',
      );
    });

    test('leaves the balance out when the person is settled', () {
      expect(
        PersonDeletionCopy.sheetNote(
          recordCount: 3,
          recurrenceCount: 0,
          balance: Money.zero,
        ),
        'Apaga também as 3 anotações.',
      );
    });

    test('has no note when there is nothing besides the person', () {
      expect(
        PersonDeletionCopy.sheetNote(
          recordCount: 0,
          recurrenceCount: 0,
          balance: Money.zero,
        ),
        isNull,
      );
    });

    test('names what it can not count in general', () {
      expect(
        PersonDeletionCopy.sheetNote(
          recordCount: null,
          recurrenceCount: null,
          balance: toReceive,
        ),
        'Apaga também as anotações, as repetições e o saldo.',
      );
    });
  });

  group('dialogMessage', () {
    test('says how many records and recurrences and which balance go away, as drawn', () {
      expect(
        PersonDeletionCopy.dialogMessage(
          recordCount: 16,
          recurrenceCount: 2,
          balance: toReceive,
        ),
        'Também serão apagadas as 16 anotações, as 2 repetições e o saldo de '
        'R\$${nbsp}95,00 a receber. Não dá para desfazer.',
      );
    });

    test('leaves the recurrences out when the person has none', () {
      expect(
        PersonDeletionCopy.dialogMessage(
          recordCount: 16,
          recurrenceCount: 0,
          balance: toReceive,
        ),
        'Também serão apagadas as 16 anotações e o saldo de '
        'R\$${nbsp}95,00 a receber. Não dá para desfazer.',
      );
    });

    test('calls a negative balance one to pay, without the sign', () {
      expect(
        PersonDeletionCopy.dialogMessage(
          recordCount: 2,
          recurrenceCount: 0,
          balance: const Money(cents: -8000),
        ),
        'Também serão apagadas as 2 anotações e o saldo de '
        'R\$${nbsp}80,00 a pagar. Não dá para desfazer.',
      );
    });

    test('uses the singular for one record and one recurrence', () {
      expect(
        PersonDeletionCopy.dialogMessage(
          recordCount: 1,
          recurrenceCount: 1,
          balance: toReceive,
        ),
        'Também será apagada 1 anotação, 1 repetição e o saldo de '
        'R\$${nbsp}95,00 a receber. Não dá para desfazer.',
      );
    });

    test('leaves the balance out when the person is settled', () {
      expect(
        PersonDeletionCopy.dialogMessage(
          recordCount: 4,
          recurrenceCount: 0,
          balance: Money.zero,
        ),
        'Também serão apagadas as 4 anotações. Não dá para desfazer.',
      );
    });

    test(
      'agrees the verb with the balance when only the balance goes away',
      () {
        expect(
          PersonDeletionCopy.dialogMessage(
            recordCount: 0,
            recurrenceCount: 0,
            balance: toReceive,
          ),
          'Também será apagado o saldo de R\$${nbsp}95,00 a receber. '
          'Não dá para desfazer.',
        );
      },
    );

    test('only warns that it cannot be undone when there is nothing else to delete', () {
      expect(
        PersonDeletionCopy.dialogMessage(
          recordCount: 0,
          recurrenceCount: 0,
          balance: Money.zero,
        ),
        'Não dá para desfazer.',
      );
    });

    test('names what it can not count in general', () {
      expect(
        PersonDeletionCopy.dialogMessage(
          recordCount: null,
          recurrenceCount: null,
          balance: toReceive,
        ),
        'Também serão apagadas as anotações, as repetições e o saldo de '
        'R\$${nbsp}95,00 a receber. Não dá para desfazer.',
      );
    });
  });
}
