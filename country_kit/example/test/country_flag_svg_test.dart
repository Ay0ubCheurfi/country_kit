import 'package:country_kit/country_kit.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

// The example app depends on all three flag asset packages, so these tests
// exercise the real SVG rendering path that the core package's tests (which
// run without assets) cannot reach.
//
// Rules: assert widget structure, never pixels; use bounded pump()s once an
// SvgPicture is in the tree (vector_graphics decoding may never settle).

Widget _wrap(Widget child) =>
    Directionality(textDirection: TextDirection.ltr, child: child);

SvgAssetLoader _loaderOf(WidgetTester tester) =>
    tester.widget<SvgPicture>(find.byType(SvgPicture)).bytesLoader
        as SvgAssetLoader;

void main() {
  setUp(CountryFlag.resetAssetCache);

  testWidgets('renders the bundled SVG for every shape', (tester) async {
    final dz = Countries.byAlpha2('DZ')!;
    for (final shape in FlagShape.values) {
      await tester.pumpWidget(_wrap(CountryFlag(country: dz, shape: shape)));
      await tester.pump();
      expect(find.byType(SvgPicture), findsOneWidget, reason: shape.name);
      final loader = _loaderOf(tester);
      expect(loader.assetName, 'assets/flags/${shape.name}/DZ.svg',
          reason: shape.name);
      expect(loader.packageName, shape.packageName, reason: shape.name);
    }
  });

  testWidgets('kFlagAssetFallbacks resolve to the parent flag', (tester) async {
    await tester.pumpWidget(_wrap(const CountryFlag.fromCode('RE')));
    await tester.pump();
    expect(_loaderOf(tester).assetName, 'assets/flags/rectangle/FR.svg');

    await tester.pumpWidget(_wrap(const CountryFlag.fromCode('MP')));
    await tester.pump();
    expect(_loaderOf(tester).assetName, 'assets/flags/rectangle/US-MP.svg');
  });

  testWidgets('special flag codes render their bundled SVG', (tester) async {
    await tester
        .pumpWidget(_wrap(const CountryFlag.fromCode(SpecialFlags.scotland)));
    await tester.pump();
    expect(_loaderOf(tester).assetName, 'assets/flags/rectangle/GB-SCT.svg');
  });

  testWidgets('borderRadius clips rectangle but not circle', (tester) async {
    final dz = Countries.byAlpha2('DZ')!;
    await tester.pumpWidget(_wrap(CountryFlag(
      country: dz,
      borderRadius: BorderRadius.circular(4),
    )));
    await tester.pump();
    final clip = tester.widget<ClipRRect>(find.byType(ClipRRect));
    expect(clip.borderRadius, BorderRadius.circular(4));
    expect(
      find.descendant(
          of: find.byType(ClipRRect), matching: find.byType(SvgPicture)),
      findsOneWidget,
    );

    await tester.pumpWidget(_wrap(CountryFlag(
      country: dz,
      shape: FlagShape.circle,
      borderRadius: BorderRadius.circular(4),
    )));
    await tester.pump();
    expect(find.byType(SvgPicture), findsOneWidget);
    expect(find.byType(ClipRRect), findsNothing);
  });

  testWidgets('XK has no SVG and falls back to emoji even with assets',
      (tester) async {
    final xk = Countries.byAlpha2('XK')!;
    await tester.pumpWidget(_wrap(CountryFlag(country: xk)));
    await tester.pump();
    expect(find.byType(SvgPicture), findsNothing);
    expect(find.text('🇽🇰'), findsOneWidget);
  });

  testWidgets('resolved cache renders the SVG with no blank frame',
      (tester) async {
    final dz = Countries.byAlpha2('DZ')!;
    // Warm the cache (first load goes through the FutureBuilder).
    await tester.pumpWidget(_wrap(CountryFlag(country: dz)));
    await tester.pump();
    expect(find.byType(SvgPicture), findsOneWidget);

    // A fresh tree must resolve synchronously: SvgPicture on the very first
    // frame, no blank SizedBox flash.
    final fr = Countries.byAlpha2('FR')!;
    await tester.pumpWidget(_wrap(CountryFlag(country: fr)));
    expect(find.byType(SvgPicture), findsOneWidget);
    expect(_loaderOf(tester).assetName, 'assets/flags/rectangle/FR.svg');
  });

  testWidgets('SVG path sizing: rectangle 3:2, square and circle 1:1',
      (tester) async {
    final dz = Countries.byAlpha2('DZ')!;
    for (final (shape, width) in [
      (FlagShape.rectangle, 36.0),
      (FlagShape.square, 24.0),
      (FlagShape.circle, 24.0),
    ]) {
      await tester.pumpWidget(_wrap(Center(
        child: CountryFlag(country: dz, shape: shape, size: 24),
      )));
      await tester.pump();
      expect(find.byType(SvgPicture), findsOneWidget, reason: shape.name);
      expect(tester.getSize(find.byType(CountryFlag)), Size(width, 24),
          reason: shape.name);
    }
  });
}
