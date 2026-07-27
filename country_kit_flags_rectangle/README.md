# country_kit_flags_rectangle

Rectangle SVG flag assets for [country_kit](https://pub.dev/packages/country_kit).

Add this package next to `country_kit` only if your app renders rectangle
flags — each shape ships as its own package (~1 MB) so apps never bundle
shapes they don't use. Without any shape package, `CountryFlag` falls back
to emoji flags.

```yaml
dependencies:
  country_kit: ^0.1.0
  country_kit_flags_rectangle: ^0.1.0
```

```dart
CountryFlag(country: Countries.byAlpha2('DZ')!, shape: FlagShape.rectangle)
```

Flag SVGs are from the free [Untitled UI flag set](https://www.untitledui.com/resources/flags).
