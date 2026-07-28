import 'package:flutter/foundation.dart';

/// One of the extra non-ISO-3166-1 flags bundled in the shape asset packages:
/// subdivisions (Scotland, Sicily, Hawaii), organizations (EU, UN) and other
/// regions shipped by the source icon set.
///
/// Deliberately not a [Country]: there is no dial code, currency, continent
/// or emoji, so a [SpecialFlag] can never leak into a phone picker. Render it
/// with `CountryFlag.fromCode(flag.code)`.
@immutable
class SpecialFlag {
  /// Creates a special flag entry; see [SpecialFlags.flags] for the bundled
  /// set.
  const SpecialFlag({
    required this.code,
    required this.name,
    this.nativeName,
    this.aliases = const [],
    this.parentCode,
  });

  /// Uppercase flag asset code, e.g. `GB-SCT`. ISO 3166-2 where one exists;
  /// otherwise the source icon set's own code.
  final String code;

  /// English name, e.g. `Scotland`.
  final String name;

  /// Name in the region's own language, e.g. `Alba`, when it differs from
  /// [name].
  final String? nativeName;

  /// Extra searchable strings: nicknames (`Saltire`), alternate spellings,
  /// and Latin transliterations of non-Latin native names.
  final List<String> aliases;

  /// ISO 3166-1 alpha-2 code of the country this flag belongs to, or null
  /// for supranational organizations (EU, UN) and codes with no parent.
  final String? parentCode;

  /// Special flags are equal when their [code] matches.
  @override
  bool operator ==(Object other) =>
      other is SpecialFlag && other.code == code;

  @override
  int get hashCode => code.hashCode;

  @override
  String toString() => 'SpecialFlag($code, $name)';
}
