/// Fixed sizes shared by several components (`docs/design/proposta.md` §4.3
/// and §4.4).
abstract final class OweMeSizes {
  /// The smallest touch target.
  static const double minTouchTarget = 48;

  /// Visible height of a chip; Material's padded tap target makes it 48.
  static const double chip = 44;

  /// Height of the full-width button in the steps' footer.
  static const double bottomActionButton = 52;

  /// Height of the floating "Anotar" button.
  static const double fab = 56;
}
