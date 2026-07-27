import 'package:country_kit/country_kit.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Runs in the example app context where all three shape asset packages are
/// dependencies, so the real asset manifest is available.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // The Untitled UI flag set ships no Kosovo flag; CountryFlag falls back
  // to emoji/placeholder for it.
  const missingFlagCodes = {'XK'};

  test('every country resolves to a bundled SVG in every shape', () async {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final assets = manifest.listAssets().toSet();
    for (final shape in FlagShape.values) {
      for (final c in Countries.all) {
        final code = c.alpha2;
        if (missingFlagCodes.contains(code)) continue;
        final direct = 'packages/${shape.packageName}/assets/flags/'
            '${shape.name}/$code.svg';
        final fallback = kFlagAssetFallbacks[code];
        final viaFallback = 'packages/${shape.packageName}/assets/flags/'
            '${shape.name}/$fallback.svg';
        expect(
          assets.contains(direct) ||
              (fallback != null && assets.contains(viaFallback)),
          isTrue,
          reason: '$code has no ${shape.name} flag asset',
        );
      }
    }
  });

  test('every special flag has a bundled SVG in every shape', () async {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final assets = manifest.listAssets().toSet();
    for (final shape in FlagShape.values) {
      for (final flag in SpecialFlags.flags) {
        expect(
          assets.contains('packages/${shape.packageName}/assets/flags/'
              '${shape.name}/${flag.code}.svg'),
          isTrue,
          reason: '${flag.name} (${flag.code}) has no ${shape.name} '
              'flag asset',
        );
      }
    }
  });
}
