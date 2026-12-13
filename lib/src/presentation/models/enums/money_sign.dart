/// The sign shown before an amount. The amount itself is always shown
/// without one, so the sign is a separate choice: rows of records show it,
/// balances do not.
enum MoneySign {
  none(''),
  plus('+'),

  /// The typographic minus (U+2212), the width of "+", not a hyphen.
  minus('−');

  final String symbol;

  const MoneySign(this.symbol);
}
