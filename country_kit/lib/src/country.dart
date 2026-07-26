import 'package:flutter/foundation.dart';

import 'continent.dart';
import 'phone_format.dart';
import 'translation_registry.dart' as translation_registry;

/// Immutable data for a single ISO 3166-1 country.
@immutable
class Country {
  const Country({
    required this.name,
    required this.officialName,
    required this.nativeName,
    required this.alpha2,
    required this.alpha3,
    required this.numericCode,
    required this.dialCode,
    required this.currencyCode,
    required this.currencyName,
    required this.currencySymbol,
    required this.continent,
    required this.subregion,
    required this.capital,
    required this.languages,
    required this.phoneExample,
    this.phoneFormats = const [],
    required this.phoneMinLength,
    required this.phoneMaxLength,
  });

  /// English common name, e.g. `Algeria`.
  final String name;

  /// English official name, e.g. `People's Democratic Republic of Algeria`.
  final String officialName;

  /// Common name in the country's own (first) language, e.g. `الجزائر`.
  /// Null when no native name is recorded.
  final String? nativeName;

  /// ISO 3166-1 alpha-2 code, uppercase, e.g. `DZ`.
  final String alpha2;

  /// ISO 3166-1 alpha-3 code, uppercase, e.g. `DZA`.
  final String alpha3;

  /// ISO 3166-1 numeric code as a zero-padded string, e.g. `012`.
  /// Null for a few territories without an assigned code.
  final String? numericCode;

  /// International calling code with leading `+`, e.g. `+213`.
  /// Null for territories without one (Antarctica, Heard Island).
  final String? dialCode;

  /// ISO 4217 code of the (primary) currency, e.g. `DZD`.
  final String? currencyCode;

  /// English name of the currency, e.g. `Algerian dinar`.
  final String? currencyName;

  /// Currency symbol, e.g. `د.ج`.
  final String? currencySymbol;

  /// Continent (or region) this country belongs to. See [Continent].
  final Continent continent;

  /// Subregion, e.g. `Northern Africa`. Null for some territories.
  final String? subregion;

  /// Capital city, e.g. `Algiers`. Null where none exists.
  final String? capital;

  /// English names of the official languages, e.g. `[Arabic]`.
  final List<String> languages;

  /// A valid example mobile number in national format, digits only,
  /// e.g. `551234567`.
  final String? phoneExample;

  /// Ways of displaying this country's national numbers, most common first.
  /// The first entry always matches [phoneExample]; later entries apply to
  /// numbers with other leading digits. Empty when no format data exists.
  final List<PhoneFormat> phoneFormats;

  /// Display mask for national mobile numbers where `#` is a digit,
  /// e.g. `### ## ## ##` — the mask of the first entry in [phoneFormats].
  /// Null when no format data exists.
  String? get phoneMask =>
      phoneFormats.isEmpty ? null : phoneFormats.first.mask;

  /// Minimum national number length (digits, no dial code).
  final int? phoneMinLength;

  /// Maximum national number length (digits, no dial code).
  final int? phoneMaxLength;

  /// Flag emoji derived from [alpha2] regional-indicator symbols, e.g. 🇩🇿.
  ///
  /// Returns [alpha2] as plain uppercase text when it is not two A-Z letters
  /// (only possible for user-constructed instances). Rendering is platform
  /// dependent: Windows shows letter pairs instead of flag glyphs.
  String get flagEmoji {
    final upper = alpha2.toUpperCase();
    final isTwoLetters = upper.length == 2 &&
        upper.codeUnits.every((c) => c >= 0x41 && c <= 0x5A);
    if (!isTwoLetters) return upper;
    return String.fromCharCodes(upper.codeUnits.map((c) => 0x1F1E6 + c - 0x41));
  }

  /// [name] translated into [languageCode] (ISO 639-1, e.g. `fr`).
  ///
  /// Translations are opt-in: import the language's library from
  /// `package:country_kit/l10n/` and call its register function once
  /// (e.g. `registerCountryNamesFr()`). Unregistered languages — and
  /// countries missing from a registered map — fall back to the English
  /// [name].
  String nameIn(String languageCode) =>
      translation_registry.translatedName(
          languageCode.toLowerCase(), alpha2) ??
      name;

  /// Whether this country ships at least one [PhoneFormat].
  bool get hasPhoneFormat => phoneFormats.isNotEmpty;

  /// [input] formatted with this country's phone format.
  ///
  /// Multi-format countries pick the format matching [input]'s leading
  /// digits (see [selectPhoneFormat]). Non-digits in [input] are ignored, so
  /// re-formatting an already formatted number is safe. Returns the bare
  /// digits when the country has no format data.
  ///
  /// ```dart
  /// Countries.byAlpha2('DZ')!.formatPhoneNumber('551234567'); // '551 23 45 67'
  /// ```
  ///
  /// For live formatting in a `TextField`, use `PhoneInputFormatter`.
  String formatPhoneNumber(String input) {
    final digits = digitsOnly(input);
    return formatNationalNumber(digits,
        mask: selectPhoneFormat(phoneFormats, digits)?.mask);
  }

  /// Checks [input]'s digit count against [phoneMinLength]/[phoneMaxLength].
  ///
  /// Countries with no length data report [PhoneNumberValidity.valid] for any
  /// non-empty input — see [validateNationalNumber].
  PhoneNumberValidity validatePhoneNumber(String input) =>
      validateNationalNumber(
        input,
        minLength: phoneMinLength,
        maxLength: phoneMaxLength,
      );

  @override
  bool operator ==(Object other) => other is Country && other.alpha2 == alpha2;

  @override
  int get hashCode => alpha2.hashCode;

  @override
  String toString() => 'Country($alpha2, $name)';
}
