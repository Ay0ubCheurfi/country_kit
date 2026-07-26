import 'package:country_kit/country_kit.dart';

/// Minimal user-constructed country for identity/guard tests.
///
/// Shared by the test files so a new [Country] field only has to be added
/// here, not in every hand-written literal.
Country testCountry(
  String alpha2, {
  String name = 'Testland',
  String? dialCode,
  String? phoneExample,
  String? phoneMask,
  List<PhoneFormat>? phoneFormats,
  int? phoneMinLength,
  int? phoneMaxLength,
}) =>
    Country(
      name: name,
      officialName: name,
      nativeName: null,
      alpha2: alpha2,
      alpha3: 'ZZZ',
      numericCode: null,
      dialCode: dialCode,
      currencyCode: null,
      currencyName: null,
      currencySymbol: null,
      continent: Continent.africa,
      subregion: null,
      capital: null,
      languages: const [],
      phoneExample: phoneExample,
      phoneFormats: phoneFormats ??
          (phoneMask == null ? const [] : [PhoneFormat(mask: phoneMask)]),
      phoneMinLength: phoneMinLength,
      phoneMaxLength: phoneMaxLength,
    );
