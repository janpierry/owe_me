import 'package:flutter/material.dart';
import 'package:owe_me/src/core/presentation/design_system/money_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/neutral_colors.dart';
import 'package:owe_me/src/domain/entities/monetary_record.dart';
import 'package:owe_me/src/domain/enums/owe_type.dart';
import 'package:owe_me/src/presentation/models/enums/money_sign.dart';

/// The kinds of record as the user sees them, in the order of the type
/// buttons: "Me deve" · "Eu devo" · "Me pagou" (`docs/design/proposta.md`
/// §3.2 and §7.3).
///
/// The domain splits them differently: an [OweRecord] with an [OweType], or a
/// [PaymentRecord]. [fromRecord] and [fromOweType] map from the domain;
/// [oweType] and [isPayment] map back.
enum RecordKind {
  /// They owe me: an [OweType.debt]. Raises their balance.
  theyOweMe(
    label: 'Me deve',
    icon: Icons.north_east,
    sign: MoneySign.plus,
    personQuestion: 'Quem te deve?',
  ),

  /// I owe them: an [OweType.credit]. Lowers their balance.
  iOweThem(
    label: 'Eu devo',
    icon: Icons.south_west,
    sign: MoneySign.minus,
    personQuestion: 'Para quem você deve?',
  ),

  /// They paid me: a [PaymentRecord]. Lowers their balance.
  theyPaidMe(
    label: 'Me pagou',
    icon: Icons.check_circle_outline,
    sign: MoneySign.minus,
    personQuestion: 'Quem te pagou?',
  );

  /// pt-BR label of the type button and of the record row.
  final String label;

  /// ↗ for "Me deve", ↙ for "Eu devo", ✓ for "Me pagou".
  final IconData icon;

  /// How a record of this kind moves the person's balance, shown before its
  /// amount in the history.
  final MoneySign sign;

  /// The label above the person chips in the record flow's first step. Read
  /// with the chosen person it makes a sentence ("Quem te deve? Ana Paula"),
  /// so a wrong type sounds wrong (`docs/design/proposta.md` §3.3).
  final String personQuestion;

  const RecordKind({
    required this.label,
    required this.icon,
    required this.sign,
    required this.personQuestion,
  });

  /// The kind preselected in a new record: about 99% of records are
  /// "Me deve".
  static const RecordKind initial = theyOweMe;

  static RecordKind fromOweType(OweType oweType) => switch (oweType) {
    OweType.debt => theyOweMe,
    OweType.credit => iOweThem,
  };

  static RecordKind fromRecord(MonetaryRecord record) => switch (record) {
    OweRecord(:final oweType) => fromOweType(oweType),
    PaymentRecord() => theyPaidMe,
  };

  /// The [OweType] of an [OweRecord] of this kind, or null for a payment.
  OweType? get oweType => switch (this) {
    theyOweMe => OweType.debt,
    iOweThem => OweType.credit,
    theyPaidMe => null,
  };

  /// Whether records of this kind are [PaymentRecord]s.
  bool get isPayment => this == theyPaidMe;

  /// Color of the amount: green for "Me deve", orange for "Eu devo", plain
  /// ink for a payment.
  Color moneyColor(BuildContext context) => switch (this) {
    theyOweMe => context.moneyColors.aFavor,
    iOweThem => context.moneyColors.contra,
    theyPaidMe => context.neutralColors.tinta,
  };

  /// Color of [icon].
  Color iconColor(BuildContext context) => switch (this) {
    theyOweMe => context.moneyColors.aFavor,
    iOweThem => context.moneyColors.contra,
    theyPaidMe => context.neutralColors.tinta2,
  };

  /// Background of the circle behind [icon] in the history rows.
  Color iconBackgroundColor(BuildContext context) => switch (this) {
    theyOweMe => context.moneyColors.aFavorFundo,
    iOweThem => context.moneyColors.contraFundo,
    theyPaidMe => context.neutralColors.superficie2,
  };
}
