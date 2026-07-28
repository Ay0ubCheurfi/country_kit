## 0.3.0

### Added

- `SpecialFlag`, a model for the 29 extra non-ISO flags bundled in the asset
  packages, carrying an English name, native name, search aliases and the
  alpha-2 code of the country the flag belongs to.
- `SpecialFlags.flags` (the full list, name-sorted), `SpecialFlags.codes`,
  `SpecialFlags.byCode`, `SpecialFlags.search` and `SpecialFlags.byCountry`.
  `SpecialFlags.search('scotland')` now finds the Scottish flag, which no
  API could reach by name before. The search shares `Countries.search`'s
  relevance scoring and diacritic folding, and returns `List<SpecialFlag>`,
  never `List<Country>` — these entries have no dial code, currency or
  continent, so they cannot reach a phone picker unless you opt in.
- `Country.specialFlags`, shorthand for `SpecialFlags.byCountry(alpha2)`.
- `Countries.byCurrency`: countries using an ISO 4217 code —
  `byCurrency('EUR')` returns the eurozone.
- `Countries.search` now resolves common English alternate names: `burma`,
  `england`, `great britain`, `persia`, `east timor`, `czech republic`,
  `usa` and `america` find their countries.
- `SpecialFlags.northernCyprus` (`XC`), `.southOssetia` (`XO`) and
  `.somaliland` (`XS`) — names identified from the bundled artwork.

### Deprecated

Nothing stops compiling in 0.3.0; all of the below are removed in 0.4.0.

- `SpecialFlags.all` — use `SpecialFlags.codes` (same codes) or
  `SpecialFlags.flags` (full objects).
- `SpecialFlags.tibet` — `TB.svg` is byte-identical to `TV.svg` (Tuvalu) in
  all three shape packages: the source icon set ships the Tuvaluan flag
  under that code, not the Tibetan one. Use `Countries.byAlpha2('TV')`.
- `SpecialFlags.bonaire` — `BQ` is a regular ISO 3166-1 country; use
  `Countries.byAlpha2('BQ')`.
- `SpecialFlags.xc`, `.xo`, `.xs` — renamed to `.northernCyprus`,
  `.southOssetia`, `.somaliland`.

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
