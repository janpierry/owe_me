import 'package:flutter/material.dart';
import 'package:owe_me/src/core/presentation/design_system/money_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/neutral_colors.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';

/// Where a person's balance stands, as the Home's person rows say it
/// (`docs/design/proposta.md` §4.4, "Linha de pessoa").
///
/// The values are in the order of the Home list: who owes you, whom you owe,
/// then the settled (§5, "Main").
enum BalanceStanding {
  /// A positive balance: the person owes you.
  owesMe(phrase: 'te deve'),

  /// A negative balance: you owe the person.
  iOwe(phrase: 'você deve'),

  /// A zero balance.
  settled(phrase: 'quites');

  /// pt-BR phrase under the person's name.
  final String phrase;

  const BalanceStanding({required this.phrase});

  static BalanceStanding of(Money balance) {
    if (balance > Money.zero) return owesMe;
    if (balance < Money.zero) return iOwe;
    return settled;
  }

  /// Color of the amount: green in your favor, orange against you, and
  /// secondary ink when there is nothing to pay.
  Color moneyColor(BuildContext context) => switch (this) {
    owesMe => context.moneyColors.aFavor,
    iOwe => context.moneyColors.contra,
    settled => context.neutralColors.tinta2,
  };
}
