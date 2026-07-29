/// Process-wide storage for registered country-name translations.
///
/// Internal: the public surface is `Countries.registerTranslations` and
/// `Country.nameIn`. Lives in its own import-free library so both
/// `country.dart` and `countries.dart` can reach it without a cycle.
library;

/// Lowercase language code -> alpha-2 code -> localized name.
final Map<String, Map<String, String>> translationsByLanguage = {};

/// Bumped on every mutation. The search index caches the value it was built
/// against and rebuilds lazily when it changes.
int translationsVersion = 0;

/// The registered name of [alpha2] in [languageCode], or null.
/// [languageCode] must already be lowercase.
String? translatedName(String languageCode, String alpha2) =>
    translationsByLanguage[languageCode]?[alpha2];

/// Registers (or replaces) the name map for [languageCode].
void registerTranslations(String languageCode, Map<String, String> names) {
  translationsByLanguage[languageCode.toLowerCase()] =
      Map.unmodifiable(names);
  translationsVersion++;
}

/// Removes every registered translation. Test hook.
void clearTranslations() {
  translationsByLanguage.clear();
  translationsVersion++;
}
