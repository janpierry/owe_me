import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_palette.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_theme.dart';
import 'package:owe_me/src/core/presentation/extensions/dartz_extensions.dart';
import 'package:owe_me/src/domain/entities/monetary_record.dart';
import 'package:owe_me/src/domain/enums/owe_type.dart';
import 'package:owe_me/src/domain/enums/payment_method.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';
import 'package:owe_me/src/domain/value_objects/record_amount.dart';
import 'package:owe_me/src/presentation/models/enums/money_sign.dart';
import 'package:owe_me/src/presentation/models/enums/record_kind.dart';

void main() {
  final amount = RecordAmount.create(const Money(cents: 3200)).asRight();
  final date = DateTime(2026, 12, 9);

  OweRecord oweRecord(OweType oweType) => OweRecord.create(
    id: 1,
    amount: amount,
    date: date,
    description: 'Almoço',
    oweType: oweType,
  ).asRight();

  group('presentation', () {
    test('lists the kinds in the order of the type buttons', () {
      expect(RecordKind.values, [
        RecordKind.theyOweMe,
        RecordKind.iOweThem,
        RecordKind.theyPaidMe,
      ]);
    });

    test('has the pt-BR labels', () {
      expect(RecordKind.theyOweMe.label, 'Me deve');
      expect(RecordKind.iOweThem.label, 'Eu devo');
      expect(RecordKind.theyPaidMe.label, 'Me pagou');
    });

    test('has the artboards\' icons: ↗, ↙ and ✓', () {
      expect(RecordKind.theyOweMe.icon, Icons.north_east);
      expect(RecordKind.iOweThem.icon, Icons.south_west);
      expect(RecordKind.theyPaidMe.icon, Icons.check_circle_outline);
    });

    test('signs an amount by how it moves the balance', () {
      expect(RecordKind.theyOweMe.sign, MoneySign.plus);
      expect(RecordKind.iOweThem.sign, MoneySign.minus);
      expect(RecordKind.theyPaidMe.sign, MoneySign.minus);
    });

    test('starts a new record as "Me deve"', () {
      expect(RecordKind.initial, RecordKind.theyOweMe);
    });
  });

  group('from the domain', () {
    test('maps an OweType', () {
      expect(RecordKind.fromOweType(OweType.debt), RecordKind.theyOweMe);
      expect(RecordKind.fromOweType(OweType.credit), RecordKind.iOweThem);
    });

    test('maps a record', () {
      expect(
        RecordKind.fromRecord(oweRecord(OweType.debt)),
        RecordKind.theyOweMe,
      );
      expect(
        RecordKind.fromRecord(oweRecord(OweType.credit)),
        RecordKind.iOweThem,
      );
      expect(
        RecordKind.fromRecord(
          PaymentRecord(
            id: 2,
            amount: amount,
            date: date,
            paymentMethod: PaymentMethod.pix,
          ),
        ),
        RecordKind.theyPaidMe,
      );
    });
  });

  group('to the domain', () {
    test('gives the OweType, or null for a payment', () {
      expect(RecordKind.theyOweMe.oweType, OweType.debt);
      expect(RecordKind.iOweThem.oweType, OweType.credit);
      expect(RecordKind.theyPaidMe.oweType, isNull);
    });

    test('tells payments apart', () {
      expect(RecordKind.theyOweMe.isPayment, isFalse);
      expect(RecordKind.iOweThem.isPayment, isFalse);
      expect(RecordKind.theyPaidMe.isPayment, isTrue);
    });

    test('asks for the person in the direction of the kind', () {
      expect(RecordKind.theyOweMe.personQuestion, 'Quem te deve?');
      expect(RecordKind.iOweThem.personQuestion, 'Para quem você deve?');
      expect(RecordKind.theyPaidMe.personQuestion, 'Quem te pagou?');
    });

    test('round-trips every OweType', () {
      for (final oweType in OweType.values) {
        expect(RecordKind.fromOweType(oweType).oweType, oweType);
      }
    });
  });

  group('colors', () {
    for (final (name, theme, palette) in [
      ('light', OweMeTheme.light, OweMePalette.light),
      ('dark', OweMeTheme.dark, OweMePalette.dark),
    ]) {
      testWidgets('come from the $name theme', (tester) async {
        late BuildContext context;
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: Builder(
              builder: (c) {
                context = c;
                return const SizedBox();
              },
            ),
          ),
        );

        expect(RecordKind.theyOweMe.moneyColor(context), palette.aFavor);
        expect(RecordKind.iOweThem.moneyColor(context), palette.contra);
        expect(RecordKind.theyPaidMe.moneyColor(context), palette.tinta);

        expect(RecordKind.theyOweMe.iconColor(context), palette.aFavor);
        expect(RecordKind.iOweThem.iconColor(context), palette.contra);
        expect(RecordKind.theyPaidMe.iconColor(context), palette.tinta2);

        expect(
          RecordKind.theyOweMe.iconBackgroundColor(context),
          palette.aFavorFundo,
        );
        expect(
          RecordKind.iOweThem.iconBackgroundColor(context),
          palette.contraFundo,
        );
        expect(
          RecordKind.theyPaidMe.iconBackgroundColor(context),
          palette.superficie2,
        );
      });
    }
  });
}
