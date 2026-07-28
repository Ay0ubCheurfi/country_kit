/// Continent (or region) a country belongs to.
///
/// Values mirror the `region` field of the upstream dataset. Note
/// [Continent.antarctic] is the upstream spelling — not "Antarctica".
///
/// There is no display-name getter: use [name] for the raw identifier, or
/// map the value yourself when you need localized text.
enum Continent {
  /// Africa.
  africa,

  /// North, Central and South America plus the Caribbean.
  americas,

  /// Antarctica and the surrounding territories.
  antarctic,

  /// Asia.
  asia,

  /// Europe.
  europe,

  /// Australia, New Zealand and the Pacific islands.
  oceania,
}
