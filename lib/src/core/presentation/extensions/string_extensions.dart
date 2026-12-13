extension StringExtensions on String {
  String capitalize() {
    return "${this[0].toUpperCase()}${substring(1)}";
  }

  /// This text with the accents taken off its Latin letters, as a search
  /// that ignores accents needs: "Açaí" → "Acai", "Pão" → "Pao".
  ///
  /// It covers the precomposed letters of Portuguese and the other Western
  /// European languages, and drops combining accents (U+0300 to U+036F), so a
  /// decomposed "a" + "´" becomes "a" too. Other characters stay as they are.
  String removeDiacritics() {
    final buffer = StringBuffer();
    for (final rune in runes) {
      if (rune >= _firstCombiningMark && rune <= _lastCombiningMark) continue;
      final index = _accented.indexOf(String.fromCharCode(rune));
      buffer.write(
        index == -1 ? String.fromCharCode(rune) : _unaccented[index],
      );
    }
    return buffer.toString();
  }
}

const _firstCombiningMark = 0x0300;
const _lastCombiningMark = 0x036F;

// Each letter of [_accented] maps to the letter at the same index of
// [_unaccented].
const _accented = 'ÀÁÂÃÄÅàáâãäåÈÉÊËèéêëÌÍÎÏìíîïÒÓÔÕÖòóôõöÙÚÛÜùúûüÇçÑñÝýÿ';
const _unaccented = 'AAAAAAaaaaaaEEEEeeeeIIIIiiiiOOOOOoooooUUUUuuuuCcNnYyy';
