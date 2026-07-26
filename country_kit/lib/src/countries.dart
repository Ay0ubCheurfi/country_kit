import 'dart:ui';

import 'package:flutter/foundation.dart';

import 'continent.dart';
import 'country.dart';
import 'data/countries_data.dart';
import 'data/search_aliases.dart';
import 'diacritics.dart';
import 'search_index.dart';
import 'translation_registry.dart' as translation_registry;

/// Lookup API over the bundled country dataset.
abstract final class Countries {
  /// All ISO 3166-1 countries, sorted by English common name.
  static const List<Country> all = kCountries;

  static final Map<String, Country> _byAlpha2 = {
    for (final c in all) c.alpha2: c,
  };
  static final Map<String, Country> _byAlpha3 = {
    for (final c in all) c.alpha3: c,
  };
  static final Map<String, List<Country>> _byDialCode = () {
    final map = <String, List<Country>>{};
    for (final c in all) {
      final dial = c.dialCode;
      if (dial != null) (map[dial] ??= []).add(c);
    }
    return map;
  }();
  static final Map<Continent, List<Country>> _byContinent = () {
    final map = <Continent, List<Country>>{};
    for (final c in all) {
      (map[c.continent] ??= []).add(c);
    }
    return map;
  }();
  static final Map<String, List<Country>> _byCurrency = () {
    final map = <String, List<Country>>{};
    for (final c in all) {
      final currency = c.currencyCode;
      if (currency != null) (map[currency] ??= []).add(c);
    }
    return map;
  }();

  /// Country for an ISO 3166-1 alpha-2 [code] (case-insensitive), or null.
  static Country? byAlpha2(String code) => _byAlpha2[code.toUpperCase()];

  /// Country for an ISO 3166-1 alpha-3 [code] (case-insensitive), or null.
  static Country? byAlpha3(String code) => _byAlpha3[code.toUpperCase()];

  /// Countries using [dialCode] (leading `+` optional). Several countries can
  /// share one code: `+1` returns the US, Canada and more.
  static List<Country> byDialCode(String dialCode) {
    final normalized = dialCode.startsWith('+') ? dialCode : '+$dialCode';
    return List.unmodifiable(_byDialCode[normalized] ?? const <Country>[]);
  }

  /// Countries in [continent], sorted by English common name (the order is
  /// inherited from [all]).
  static List<Country> byContinent(Continent continent) =>
      List.unmodifiable(_byContinent[continent] ?? const <Country>[]);

  /// Countries using the ISO 4217 currency [code] (case-insensitive):
  /// `byCurrency('EUR')` returns the eurozone, sorted by English common name.
  static List<Country> byCurrency(String code) =>
      List.unmodifiable(_byCurrency[code.toUpperCase()] ?? const <Country>[]);

  /// Country whose English common name equals [name] (case-insensitive).
  static Country? byName(String name) {
    final lower = name.toLowerCase();
    for (final c in all) {
      if (c.name.toLowerCase() == lower) return c;
    }
    return null;
  }

  /// Countries matching [query] against English name, native name,
  /// registered translated names (see [registerTranslations]), common
  /// alternate names (`burma` finds Myanmar, `england` the United Kingdom),
  /// alpha-2/alpha-3 codes and dial code, **ordered by relevance** — exact
  /// code matches first, then name prefixes, then substring matches.
  ///
  /// Matching is diacritic-insensitive (see [foldDiacritics]), so `espana`
  /// finds `España`. Alpha-2/alpha-3 codes match by equality rather than
  /// substring — substring matching on 2-3 letter codes would flood results.
  /// Empty query returns an empty list.
  ///
  /// Ties break alphabetically, so the order is stable across calls.
  ///
  /// The first call builds a folded index of the whole dataset (a few
  /// milliseconds); later calls reuse it until a [registerTranslations]
  /// call invalidates it.
  static List<Country> search(String query) => searchRanked(_searchIndex, query);

  static List<SearchEntry<Country>>? _searchIndexCache;
  static int _searchIndexVersion = -1;

  static List<SearchEntry<Country>> get _searchIndex {
    if (_searchIndexCache == null ||
        _searchIndexVersion != translation_registry.translationsVersion) {
      _searchIndexVersion = translation_registry.translationsVersion;
      _searchIndexCache = [
        for (var i = 0; i < all.length; i++)
          SearchEntry(
            index: i,
            value: all[i],
            name: all[i].name,
            native: all[i].nativeName,
            alternates: [
              // Registered translated names, so `deutschland` finds Germany
              // once German is registered.
              for (final names
                  in translation_registry.translationsByLanguage.values)
                if (names[all[i].alpha2] case final translated?) translated,
              // Common English alternate names (Burma, Holland, USA, ...)
              // that no indexed field contains.
              ...?kSearchAliases[all[i].alpha2],
            ],
            codes: [all[i].alpha2, all[i].alpha3],
            dial: all[i].dialCode,
          ),
      ];
    }
    return _searchIndexCache!;
  }

  /// Registers localized country names for [languageCode] (case-insensitive
  /// ISO 639-1, e.g. `fr`), keyed by alpha-2 code. Replaces any map
  /// registered earlier for the same language.
  ///
  /// Registered names feed [Country.nameIn] immediately and [search] lazily
  /// (the index is rebuilt on the next call). The generated libraries under
  /// `package:country_kit/l10n/` each ship a map and a one-line register
  /// function:
  ///
  /// ```dart
  /// import 'package:country_kit/l10n/fr.dart';
  ///
  /// void main() {
  ///   registerCountryNamesFr();
  ///   runApp(const MyApp());
  /// }
  /// ```
  ///
  /// Only imported languages end up in the binary — unimported ones are
  /// tree-shaken away.
  static void registerTranslations(
          String languageCode, Map<String, String> namesByAlpha2) =>
      translation_registry.registerTranslations(languageCode, namesByAlpha2);

  /// Lowercase language codes with registered translations, in registration
  /// order.
  static Iterable<String> get registeredTranslationLanguages =>
      translation_registry.translationsByLanguage.keys;

  /// Removes every registered translation, restoring cold-start behavior.
  @visibleForTesting
  static void debugClearTranslations() =>
      translation_registry.clearTranslations();

  /// Country for [locale]'s country code, or null when the locale has none.
  static Country? ofLocale(Locale locale) {
    final code = locale.countryCode;
    return code == null ? null : byAlpha2(code);
  }

  /// Country guessed from the device locale
  /// ([PlatformDispatcher.instance.locale]); handy as a picker default.
  static Country? get current => ofLocale(PlatformDispatcher.instance.locale);
}
