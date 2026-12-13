import 'package:flutter_test/flutter_test.dart';
import 'package:owe_me/src/core/presentation/extensions/dartz_extensions.dart';
import 'package:owe_me/src/core/presentation/formatters/money_formatter.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/entities/monetary_record.dart';
import 'package:owe_me/src/domain/enums/owe_type.dart';
import 'package:owe_me/src/domain/enums/payment_method.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';
import 'package:owe_me/src/domain/value_objects/record_amount.dart';
import 'package:owe_me/src/presentation/models/record_flow/record_flow_result.dart';

void main() {
  final ana = Debtor.create(id: 1, nickname: 'Ana Paula').asRight();

  String currency(int cents) =>
      MoneyFormatter.toStringCurrency(Money(cents: cents));

  OweRecord debt({String? description = 'Cinema', int cents = 4500}) =>
      OweRecord.create(
        id: 7,
        amount: RecordAmount.create(Money(cents: cents)).asRight(),
        description: description,
        date: DateTime(2026, 12, 2),
        oweType: OweType.debt,
      ).asRight();

  final payment = PaymentRecord(
    id: 8,
    amount: RecordAmount.create(const Money(cents: 9500)).asRight(),
    date: DateTime(2026, 12, 5),
    paymentMethod: PaymentMethod.pix,
  );

  group('RecordAdded', () {
    test('names the description, the amount and the person '
        '(HomeConfirmado)', () {
      expect(
        RecordAdded(
          record: debt(description: 'Almoço', cents: 3200),
          debtor: ana,
        ).confirmation,
        'Anotado: Almoço, ${currency(3200)} para Ana Paula',
      );
    });

    test('leaves out a missing description', () {
      expect(
        RecordAdded(record: debt(description: null), debtor: ana).confirmation,
        'Anotado: ${currency(4500)} para Ana Paula',
      );
    });

    test('a payment says who paid', () {
      expect(
        RecordAdded(record: payment, debtor: ana).confirmation,
        'Anotado: pagamento de ${currency(9500)} de Ana Paula',
      );
    });
  });

  group('RecurrenceStarted', () {
    test('reads as a record added', () {
      expect(
        RecurrenceStarted(
          record: debt(description: 'Streaming', cents: 1800),
          debtor: ana,
        ).confirmation,
        'Anotado: Streaming, ${currency(1800)} para Ana Paula',
      );
    });

    test('is another result than a record added', () {
      expect(
        RecurrenceStarted(record: debt(), debtor: ana),
        isNot(RecordAdded(record: debt(), debtor: ana)),
      );
    });
  });

  group('RecordEdited', () {
    test('confirms the new version', () {
      expect(
        RecordEdited(
          record: debt(cents: 5400),
          previous: debt(),
          debtor: ana,
        ).confirmation,
        'Anotação salva: Cinema, ${currency(5400)}',
      );
    });

    test('a payment', () {
      expect(
        RecordEdited(
          record: payment,
          previous: payment,
          debtor: ana,
        ).confirmation,
        'Anotação salva: pagamento de ${currency(9500)}',
      );
    });

    test('is a different result when the version it replaced differs', () {
      expect(
        RecordEdited(record: debt(), previous: debt(cents: 100), debtor: ana),
        isNot(RecordEdited(record: debt(), previous: debt(), debtor: ana)),
      );
    });
  });

  group('RecordDeleted', () {
    test('names what was deleted (RegistroExcluido)', () {
      expect(
        RecordDeleted(record: debt(), debtor: ana).confirmation,
        'Anotação excluída: Cinema, ${currency(4500)}',
      );
    });

    test('a payment', () {
      expect(
        RecordDeleted(record: payment, debtor: ana).confirmation,
        'Anotação excluída: pagamento de ${currency(9500)}',
      );
    });

    test('without a description, just the amount', () {
      expect(
        RecordDeleted(
          record: debt(description: '  '),
          debtor: ana,
        ).confirmation,
        'Anotação excluída: ${currency(4500)}',
      );
    });
  });

  test('the same record and person, but another outcome, is another '
      'result', () {
    expect(
      RecordAdded(record: debt(), debtor: ana),
      isNot(RecordDeleted(record: debt(), debtor: ana)),
    );
  });
}
