import 'package:owe_me/src/core/presentation/extensions/string_extensions.dart';
import 'package:owe_me/src/domain/entities/favorite_description.dart';

/// [text] as the favorites are searched and matched: trimmed, lower case,
/// without accents, so "acai " finds "Açaí".
String favoriteSearchKey(String text) =>
    text.trim().toLowerCase().removeDiacritics();

extension FavoriteDescriptionSearch on Iterable<FavoriteDescription> {
  /// The favorite that [text] already is, ignoring case, accents and the
  /// spaces around it; null when [text] is empty or matches none. Its star
  /// shows filled.
  FavoriteDescription? matching(String text) {
    final key = favoriteSearchKey(text);
    if (key.isEmpty) return null;
    return where((favorite) => favoriteSearchKey(favorite.description) == key)
        .firstOrNull;
  }
}
