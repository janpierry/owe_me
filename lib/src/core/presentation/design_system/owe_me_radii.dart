import 'package:flutter/painting.dart';

/// Corner radii (`docs/design/proposta.md` §4.3).
abstract final class OweMeRadii {
  /// Text fields.
  static const double field = 12;

  /// Lists, type buttons and the notice box.
  static const double list = 16;

  /// The floating "Anotar" button.
  static const double fab = 18;

  /// Balance and summary cards.
  static const double card = 20;

  /// Sheets and dialogs.
  static const double sheet = 28;

  /// Chips, buttons and avatars: fully rounded ends. For a shape, prefer
  /// `StadiumBorder` or `CircleBorder`.
  static const double pill = 999;

  static const BorderRadius fieldBorder = BorderRadius.all(
    Radius.circular(field),
  );
  static const BorderRadius listBorder = BorderRadius.all(
    Radius.circular(list),
  );
  static const BorderRadius fabBorder = BorderRadius.all(Radius.circular(fab));
  static const BorderRadius cardBorder = BorderRadius.all(
    Radius.circular(card),
  );
  static const BorderRadius sheetBorder = BorderRadius.all(
    Radius.circular(sheet),
  );
}
