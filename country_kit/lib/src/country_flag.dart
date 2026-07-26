import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'countries.dart';
import 'country.dart';
import 'flag_shape.dart';

/// Territories without their own SVG that officially fly another flag.
const Map<String, String> kFlagAssetFallbacks = {
  'BL': 'FR',
  'GF': 'FR',
  'GP': 'FR',
  'MF': 'FR',
  'NC': 'FR',
  'PM': 'FR',
  'RE': 'FR',
  'TF': 'FR',
  'WF': 'FR',
  'YT': 'FR',
  'BV': 'NO',
  'SJ': 'NO',
  'GS': 'GB',
  'SH': 'GB',
  'HM': 'AU',
  'UM': 'US',
  'MP': 'US-MP',
};

/// Renders a country flag.
///
/// SVG flags come from the optional shape asset packages
/// (`country_kit_flags_rectangle` / `_square` / `_circle`). When the needed
/// package is not a dependency of the app, the widget automatically falls
/// back to the emoji flag, and finally to a placeholder showing the code —
/// tinted from the ambient text colour, so it reads correctly in light and
/// dark, and overridable via [placeholderBuilder].
/// Use [CountryFlag.emoji] to skip SVGs entirely (zero asset cost).
class CountryFlag extends StatelessWidget {
  /// Flag of [country], drawn from the [shape] asset package when available.
  CountryFlag({
    super.key,
    required Country country,
    this.shape = FlagShape.rectangle,
    this.size = 24,
    this.borderRadius,
    this.placeholderBuilder,
    this.loadingBuilder,
  })  : code = country.alpha2,
        _emojiOnly = false;

  /// Flag for a raw [code]: an ISO alpha-2 code (`DZ`) or one of the extra
  /// bundled codes such as `GB-SCT`, `EU`, `UN` (see [SpecialFlags]).
  const CountryFlag.fromCode(
    this.code, {
    super.key,
    this.shape = FlagShape.rectangle,
    this.size = 24,
    this.borderRadius,
    this.placeholderBuilder,
    this.loadingBuilder,
  }) : _emojiOnly = false;

  /// Emoji flag of [country]; needs no asset package.
  ///
  /// Rendering is platform dependent (Windows shows letter pairs).
  CountryFlag.emoji(
    Country country, {
    super.key,
    this.size = 24,
    this.placeholderBuilder,
  })  : code = country.alpha2,
        shape = FlagShape.rectangle,
        borderRadius = null,
        loadingBuilder = null,
        _emojiOnly = true;

  /// Uppercase flag asset code, e.g. `DZ` or `GB-SCT`.
  final String code;

  /// Which SVG variant to draw. Ignored in emoji mode.
  final FlagShape shape;

  /// Flag height in logical pixels. Rectangle flags are `1.5 * size` wide,
  /// square and circle flags are `size` wide.
  final double size;

  /// Optional corner rounding for rectangle/square SVG flags.
  final BorderRadius? borderRadius;

  /// Replaces the built-in placeholder — the last fallback, used when there
  /// is neither an SVG nor a usable emoji (`EU` and the other [SpecialFlags]
  /// codes when their asset package is missing). Receives the uppercased
  /// [code].
  ///
  /// The built-in placeholder derives its colours from the ambient
  /// [DefaultTextStyle], falling back to the platform brightness. That is
  /// correct inside any Material or Cupertino scaffold, but a [CountryFlag]
  /// mounted outside one cannot see an app-level theme override — supply
  /// this builder when you need exact control.
  final Widget Function(BuildContext context, String code)? placeholderBuilder;

  /// Replaces the blank box shown while the asset manifest is being read.
  ///
  /// Reachable at most once per [FlagShape] per process: the resolved asset
  /// set is cached, so every later build renders synchronously. Keep it
  /// cheap — an elaborate animation would flash for a single frame.
  final WidgetBuilder? loadingBuilder;

  final bool _emojiOnly;

  double get _width => shape == FlagShape.rectangle ? size * 1.5 : size;

  /// Per-shape cache of bundled flag asset paths, loaded from the app's
  /// asset manifest (empty when the shape package isn't a dependency).
  static final Map<FlagShape, Future<Set<String>>> _assetCache = {};

  /// Resolved values of [_assetCache], letting [build] skip the
  /// [FutureBuilder] (and its one blank frame) after the first load.
  static final Map<FlagShape, Set<String>> _resolvedAssets = {};
  static final Set<FlagShape> _warnedShapes = {};

  static Future<Set<String>> _flagAssets(FlagShape shape) {
    return _assetCache[shape] ??= _loadFlagAssets(shape).then((assets) {
      _resolvedAssets[shape] = assets;
      return assets;
    });
  }

  static Future<Set<String>> _loadFlagAssets(FlagShape shape) async {
    Set<String> assets;
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      final prefix = 'packages/${shape.packageName}/';
      assets = manifest.listAssets().where((a) => a.startsWith(prefix)).toSet();
    } catch (_) {
      assets = const {};
    }
    if (assets.isEmpty && !_warnedShapes.contains(shape)) {
      _warnedShapes.add(shape);
      debugPrint(
        'country_kit: no ${shape.name} flag assets found. Add '
        '`${shape.packageName}` to pubspec.yaml dependencies for SVG '
        'flags, or use CountryFlag.emoji. Falling back to emoji.',
      );
    }
    return assets;
  }

  @visibleForTesting
  static void resetAssetCache() {
    _assetCache.clear();
    _resolvedAssets.clear();
    _warnedShapes.clear();
  }

  String? _assetPathIn(Set<String> available) {
    final upper = code.toUpperCase();
    final prefix = 'packages/${shape.packageName}/assets/flags/${shape.name}';
    for (final candidate in [upper, kFlagAssetFallbacks[upper]]) {
      if (candidate == null) continue;
      final path = '$prefix/$candidate.svg';
      if (available.contains(path)) return path;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    if (_emojiOnly) return _emoji(context);
    final resolved = _resolvedAssets[shape];
    if (resolved != null) return _resolve(context, resolved);
    return FutureBuilder<Set<String>>(
      future: _flagAssets(shape),
      builder: (context, snapshot) {
        final available = snapshot.data;
        if (available == null) {
          return loadingBuilder?.call(context) ??
              SizedBox(width: _width, height: size);
        }
        return _resolve(context, available);
      },
    );
  }

  Widget _resolve(BuildContext context, Set<String> available) {
    final path = _assetPathIn(available);
    if (path != null) return _svg(path);
    return _isAlpha2 ? _emoji(context) : _placeholder(context);
  }

  bool get _isAlpha2 =>
      code.length == 2 &&
      code.codeUnits.every((c) => (c & ~0x20) >= 0x41 && (c & ~0x20) <= 0x5A);

  Widget _svg(String path) {
    // Manifest paths are `packages/<pkg>/...`; SvgPicture wants the package
    // split out.
    final asset = path.substring('packages/${shape.packageName}/'.length);
    Widget flag = SvgPicture.asset(
      asset,
      package: shape.packageName,
      width: _width,
      height: size,
    );
    if (borderRadius != null && shape != FlagShape.circle) {
      flag = ClipRRect(borderRadius: borderRadius!, child: flag);
    }
    return flag;
  }

  Widget _emoji(BuildContext context) {
    final country = Countries.byAlpha2(code);
    // Reachable with a non-alpha-2 code via CountryFlag.emoji(customCountry);
    // mapping such codes to regional indicators would produce garbage glyphs.
    if (country == null && !_isAlpha2) return _placeholder(context);
    final text = country?.flagEmoji ??
        String.fromCharCodes(
          code.toUpperCase().codeUnits.map((c) => 0x1F1E6 + c - 0x41),
        );
    return SizedBox(
      width: _width,
      height: size,
      child: Center(
        child: Text(text, style: TextStyle(fontSize: size * 0.78)),
      ),
    );
  }

  Widget _placeholder(BuildContext context) {
    final custom = placeholderBuilder;
    if (custom != null) return custom(context, code.toUpperCase());

    final ink = _placeholderInk(context);
    return Container(
      width: _width,
      height: size,
      decoration: BoxDecoration(
        // Both tones derive from one ink colour by alpha, so the placeholder
        // inverts correctly in dark mode without branching on brightness.
        color: ink.withAlpha(0x24),
        shape: shape == FlagShape.circle ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: shape == FlagShape.circle
            ? null
            : borderRadius ?? BorderRadius.circular(size * 0.15),
      ),
      alignment: Alignment.center,
      child: Text(
        code.toUpperCase(),
        style: TextStyle(
          fontSize: size * 0.3,
          color: ink.withAlpha(0x99),
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  /// Foreground colour to derive the placeholder tones from.
  ///
  /// [DefaultTextStyle] first: Material populates it from `ThemeData`, and
  /// Cupertino from `CupertinoThemeData`, so it tracks the *app's* theme
  /// including in-app toggles. Platform brightness is the fallback — it
  /// reports the OS setting, which is wrong for an app that forces a theme,
  /// but it is all that is available outside a scaffold. Neither requires a
  /// Material dependency.
  ///
  /// `withAlpha` rather than `withOpacity`/`withValues`: the former is
  /// deprecated from Flutter 3.27 and the latter does not exist at the 3.16
  /// floor this package supports.
  static Color _placeholderInk(BuildContext context) {
    final styleColor = DefaultTextStyle.of(context).style.color;
    if (styleColor != null) return styleColor;
    final brightness =
        MediaQuery.maybePlatformBrightnessOf(context) ?? Brightness.light;
    return brightness == Brightness.dark
        ? const Color(0xFFFFFFFF)
        : const Color(0xFF000000);
  }
}
