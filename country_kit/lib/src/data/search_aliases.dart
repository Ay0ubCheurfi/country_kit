/// Common English alternate names that appear in none of a country's
/// always-indexed fields (name, native name) but that users routinely type.
/// Merged into the [Countries.search] index as extra alternates.
///
/// Translations are opt-in, so this list must stand on its own for an
/// English-locale user with nothing registered: exonyms like 'Holland' or
/// 'Swaziland' live here even though a registered language may also carry
/// them. Keep it minimal otherwise — before adding an entry, verify the term
/// actually fails against a cold index ('Macedonia' already matches inside
/// 'North Macedonia').
const Map<String, List<String>> kSearchAliases = {
  'AE': ['UAE'],
  'CZ': ['Czech Republic'],
  'FK': ['Falklands'],
  'GB': ['England', 'Great Britain'],
  'IR': ['Persia'],
  'MM': ['Burma'],
  'NL': ['Holland'],
  'SZ': ['Swaziland'],
  'TL': ['East Timor'],
  'TR': ['Turkey'],
  'US': ['USA', 'America', 'United States of America'],
};
