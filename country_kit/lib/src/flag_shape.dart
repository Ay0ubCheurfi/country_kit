/// Shape variant of the bundled flag SVGs. Each shape lives in its own
/// asset package so apps only bundle what they depend on:
/// `country_kit_flags_rectangle`, `country_kit_flags_square`,
/// `country_kit_flags_circle`.
enum FlagShape {
  /// 3:2 rectangular flag from `country_kit_flags_rectangle`.
  rectangle,

  /// 1:1 square flag from `country_kit_flags_square`.
  square,

  /// Round flag from `country_kit_flags_circle`.
  circle;

  /// Name of the pub package holding this shape's SVG assets.
  String get packageName => 'country_kit_flags_$name';
}
