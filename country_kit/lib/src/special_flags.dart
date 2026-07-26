import 'countries.dart';
import 'country.dart';
import 'data/special_flags_data.dart';
import 'search_index.dart';
import 'special_flag.dart';

/// The extra (non ISO 3166-1) flags bundled in the shape asset packages,
/// usable with `CountryFlag.fromCode`. These have SVGs only — no emoji
/// fallback.
///
/// Kept separate from [Countries] on purpose: a [SpecialFlag] has no dial
/// code, currency or continent, so [Countries.search] never returns one and
/// a phone picker can never surface Scotland. Apps that want them opt in:
///
/// ```dart
/// final countries = Countries.search(query);
/// final extras = SpecialFlags.search(query);
/// ```
abstract final class SpecialFlags {
  /// Every bundled special flag, sorted by English name.
  static const List<SpecialFlag> flags = kSpecialFlags;

  /// The asset codes of [flags].
  static final List<String> codes =
      List.unmodifiable([for (final f in flags) f.code]);

  static final Map<String, SpecialFlag> _byCode = {
    for (final f in flags) f.code: f,
  };
  static final Map<String, List<SpecialFlag>> _byCountry = () {
    final map = <String, List<SpecialFlag>>{};
    for (final f in flags) {
      final parent = f.parentCode;
      if (parent != null) (map[parent] ??= []).add(f);
    }
    return map;
  }();

  /// Special flag for an asset [code] such as `GB-SCT` (case-insensitive),
  /// or null — including for regular ISO country codes like `BQ`.
  static SpecialFlag? byCode(String code) => _byCode[code.toUpperCase()];

  /// Special flags belonging to the country with ISO alpha-2 code [alpha2]
  /// (case-insensitive): `GB` returns Scotland, Wales and Orkney.
  static List<SpecialFlag> byCountry(String alpha2) => List.unmodifiable(
      _byCountry[alpha2.toUpperCase()] ?? const <SpecialFlag>[]);

  /// Special flags matching [query] against name, native name, aliases and
  /// asset code, **ordered by relevance** with the same scoring and
  /// diacritic-insensitive folding as [Countries.search]. Empty query
  /// returns an empty list.
  static List<SpecialFlag> search(String query) =>
      searchRanked(_searchIndex, query);

  static final List<SearchEntry<SpecialFlag>> _searchIndex = [
    for (var i = 0; i < flags.length; i++)
      SearchEntry(
        index: i,
        value: flags[i],
        name: flags[i].name,
        native: flags[i].nativeName,
        alternates: flags[i].aliases,
        codes: [flags[i].code],
      ),
  ];

  static const String europeanUnion = 'EU';
  static const String unitedNations = 'UN';
  static const String scotland = 'GB-SCT';
  static const String wales = 'GB-WLS';
  static const String orkney = 'GB-ORK';
  static const String corsica = 'FR-COR';
  static const String canaryIslands = 'IC';
  static const String sicily = 'IT-82';
  static const String sardinia = 'IT-88';
  static const String azores = 'PT-20';
  static const String madeira = 'PT-30';
  static const String ceuta = 'ES-CE';
  static const String melilla = 'EA-ML';
  static const String balearicIslands = 'ES-IB';
  static const String basqueCountry = 'ES-BV';
  static const String galapagosIslands = 'EC-W';
  static const String easterIsland = 'CL-EI';
  static const String saba = 'BQ-SA';
  static const String sintEustatius = 'BQ-SE';
  static const String britishColumbia = 'CA-BC';
  static const String hawaii = 'US-HI';
  static const String northernMarianaIslands = 'US-MP';
  static const String abkhazia = 'GE-AB';
  static const String transnistria = 'MD-SN';
  static const String northernCyprus = 'XC';
  static const String southOssetia = 'XO';
  static const String somaliland = 'XS';

  /// Unidentified code shipped by the source icon set.
  static const String flBr = 'FL-BR';
}

/// Access to a country's [SpecialFlags] entries, e.g.
/// `Countries.byAlpha2('GB')!.specialFlags` for Scotland, Wales and Orkney.
extension CountrySpecialFlags on Country {
  /// Special flags belonging to this country; empty for most countries.
  List<SpecialFlag> get specialFlags => SpecialFlags.byCountry(alpha2);
}
