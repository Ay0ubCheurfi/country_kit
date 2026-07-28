## 0.2.0

### Breaking

- `Country.continent` is now a `Continent` enum instead of a `String`.
  Migration: `'${c.continent}'` becomes `c.continent.name` for display, and
  `c.continent == 'Africa'` becomes `c.continent == Continent.africa`.
- `Countries.search` returns results ordered by relevance instead of
  alphabetically. Exact alpha-2/alpha-3 and dial codes rank first, then name
  prefixes, then word-start matches, then substring matches; ties break
  alphabetically so the order stays stable across calls.
- `Countries.search` is now diacritic-insensitive, so it can return *more*
  results than before: `search('espana')` now matches España.

### Added

- `Continent` enum and `Countries.byContinent(Continent)`.
- `PhoneInputFormatter`, a `TextInputFormatter` that applies a country's
  phone mask as the user types — handles mid-string insertion, backspacing
  over a separator, and pasting an already-formatted number.
- `formatNationalNumber`, `validateNationalNumber`, `digitsOnly` and the
  `PhoneNumberValidity` enum for use without a `Country`.
- `Country.formatPhoneNumber`, `Country.validatePhoneNumber` and
  `Country.hasPhoneFormat`.
- `foldDiacritics`, the folding primitive behind the new search, exported so
  callers can highlight matches consistently.
- `CountryFlag.placeholderBuilder` and `CountryFlag.loadingBuilder`.

### Changed

- The `CountryFlag` placeholder now tints itself from the ambient
  `DefaultTextStyle` (falling back to platform brightness) instead of a
  hardcoded light grey, so it is legible in dark mode. Appearance in light
  mode is essentially unchanged. No Material dependency was added.

## 0.1.0

- Initial release.
- 250-country dataset: names, ISO codes, dial codes, currencies, capitals,
  languages, localized names (~25 languages), phone masks/lengths/examples.
- `Countries` lookup API: byAlpha2/byAlpha3/byDialCode/byName/search,
  ofLocale, current.
- `CountryFlag` widget: rectangle/square/circle SVGs via optional shape
  asset packages, emoji mode, automatic fallback chain.
- `SpecialFlags` extra codes (Scotland, EU, UN, ...).
