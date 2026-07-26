import 'package:country_kit/country_kit.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_country.dart';

void main() {
  setUp(CountryFlag.resetAssetCache);

  // Core package tests run without the shape asset packages, so the widget
  // must fall back to emoji (or a placeholder for non-ISO codes).
  testWidgets('falls back to emoji when asset package missing', (tester) async {
    final dz = Countries.byAlpha2('DZ')!;
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: CountryFlag(country: dz, shape: FlagShape.circle),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('🇩🇿'), findsOneWidget);
  });

  testWidgets('emoji constructor renders emoji text', (tester) async {
    final us = Countries.byAlpha2('US')!;
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: CountryFlag.emoji(us, size: 32),
      ),
    );
    expect(find.text('🇺🇸'), findsOneWidget);
  });

  testWidgets('special code without asset shows placeholder with code',
      (tester) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: CountryFlag.fromCode(SpecialFlags.scotland),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('GB-SCT'), findsOneWidget);
  });

  testWidgets('lowercase codes are normalized', (tester) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: CountryFlag.fromCode('dz'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('🇩🇿'), findsOneWidget);
  });

  testWidgets('XK falls back to its emoji, not a placeholder', (tester) async {
    final xk = Countries.byAlpha2('XK')!;
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: CountryFlag(country: xk),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('🇽🇰'), findsOneWidget);
    expect(find.text('XK'), findsNothing);
  });

  testWidgets('borderRadius is a no-op on the emoji fallback', (tester) async {
    final dz = Countries.byAlpha2('DZ')!;
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: CountryFlag(country: dz, borderRadius: BorderRadius.circular(8)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('🇩🇿'), findsOneWidget);
    expect(find.byType(ClipRRect), findsNothing);
  });

  testWidgets('placeholder honors borderRadius', (tester) async {
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: CountryFlag.fromCode(
          SpecialFlags.scotland,
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final decoration = tester
        .widget<Container>(find.byType(Container))
        .decoration! as BoxDecoration;
    expect(decoration.borderRadius, BorderRadius.circular(8));
    expect(decoration.shape, BoxShape.rectangle);
  });

  testWidgets('circle placeholder is circular and ignores borderRadius',
      (tester) async {
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: CountryFlag.fromCode(
          SpecialFlags.scotland,
          shape: FlagShape.circle,
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final decoration = tester
        .widget<Container>(find.byType(Container))
        .decoration! as BoxDecoration;
    expect(decoration.shape, BoxShape.circle);
    expect(decoration.borderRadius, isNull);
  });

  testWidgets('emoji constructor with a non-ISO code shows placeholder',
      (tester) async {
    final custom = testCountry('X1');
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: CountryFlag.emoji(custom),
      ),
    );
    expect(find.text('X1'), findsOneWidget);
    expect(find.byType(Container), findsOneWidget);
  });

  testWidgets('placeholderBuilder replaces the built-in placeholder',
      (tester) async {
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: CountryFlag.fromCode(
          SpecialFlags.scotland,
          placeholderBuilder: (context, code) => Text('custom $code'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('custom GB-SCT'), findsOneWidget);
    expect(find.byType(Container), findsNothing);
  });

  testWidgets('placeholder tint follows the ambient text colour',
      (tester) async {
    Future<Color> backgroundWithInk(Color ink) async {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: DefaultTextStyle(
            style: TextStyle(color: ink),
            child: const CountryFlag.fromCode(SpecialFlags.scotland),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final decoration = tester
          .widget<Container>(find.byType(Container))
          .decoration! as BoxDecoration;
      return decoration.color!;
    }

    // Assert the two differ rather than pinning exact ARGB, so the alpha
    // constants stay free to change.
    final onDark = await backgroundWithInk(const Color(0xFFFFFFFF));
    final onLight = await backgroundWithInk(const Color(0xFF000000));
    expect(onDark, isNot(onLight));
  });

  testWidgets('loadingBuilder fills the frame before assets resolve',
      (tester) async {
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: CountryFlag.fromCode(
          SpecialFlags.scotland,
          loadingBuilder: (context) => const Text('loading'),
        ),
      ),
    );
    // First frame: the asset manifest future has not completed yet.
    expect(find.text('loading'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('loading'), findsNothing);
    expect(find.text('GB-SCT'), findsOneWidget);
  });

  testWidgets('rectangle is 3:2, square and circle 1:1', (tester) async {
    final dz = Countries.byAlpha2('DZ')!;
    for (final (shape, width) in [
      (FlagShape.rectangle, 36.0),
      (FlagShape.square, 24.0),
      (FlagShape.circle, 24.0),
    ]) {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: CountryFlag(country: dz, shape: shape, size: 24),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final size = tester.getSize(find.byType(CountryFlag));
      expect(size, Size(width, 24), reason: shape.name);
    }
  });
}
