import 'package:equatable/equatable.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';
import 'package:owe_me/src/presentation/models/enums/balance_standing.dart';

/// The two sides of the Home card: what people owe you and what you owe them
/// (`docs/design/proposta.md` §4.4, "Cartão de saldo").
///
/// The sides are kept apart rather than netted: Ana owing you R$ 95 and you
/// owing Marcos R$ 80 is not "R$ 15 in your favor".
final class HomeSummary extends Equatable {
  /// "Te devem": the sum of the positive balances.
  final Money owedToMe;

  /// How many people have a positive balance.
  final int peopleWhoOweMe;

  /// "Você deve": the sum of the negative balances, as a magnitude, so it is
  /// never negative.
  final Money iOwe;

  /// How many people have a negative balance.
  final int peopleIOwe;

  const HomeSummary({
    required this.owedToMe,
    required this.peopleWhoOweMe,
    required this.iOwe,
    required this.peopleIOwe,
  });

  factory HomeSummary.of(Iterable<Debtor> people) {
    var owedToMe = Money.zero;
    var peopleWhoOweMe = 0;
    var iOwe = Money.zero;
    var peopleIOwe = 0;
    for (final person in people) {
      final balance = person.totalDebt;
      switch (BalanceStanding.of(balance)) {
        case BalanceStanding.owesMe:
          owedToMe += balance;
          peopleWhoOweMe++;
        case BalanceStanding.iOwe:
          iOwe -= balance;
          peopleIOwe++;
        case BalanceStanding.settled:
          break;
      }
    }
    return HomeSummary(
      owedToMe: owedToMe,
      peopleWhoOweMe: peopleWhoOweMe,
      iOwe: iOwe,
      peopleIOwe: peopleIOwe,
    );
  }

  @override
  List<Object?> get props => [owedToMe, peopleWhoOweMe, iOwe, peopleIOwe];
}
