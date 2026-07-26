import 'dart:ui';

import 'package:country_kit/country_kit.dart';
import 'package:country_kit/l10n/fr.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_country.dart';

void main() {
  group('dataset integrity', () {
    test('has at least 240 countries', () {
      expect(Countries.all.length, greaterThanOrEqualTo(240));
    });

    test('alpha2 and alpha3 codes are unique and well-formed', () {
      final alpha2 = Countries.all.map((c) => c.alpha2).toSet();
      final alpha3 = Countries.all.map((c) => c.alpha3).toSet();
      expect(alpha2.length, Countries.all.length);
      expect(alpha3.length, Countries.all.length);
      for (final c in Countries.all) {
        expect(c.alpha2, matches(RegExp(r'^[A-Z]{2}$')));
        expect(c.alpha3, matches(RegExp(r'^[A-Z]{3}$')));
        expect(c.name, isNotEmpty);
        expect(c.officialName, isNotEmpty);
      }
    });

    test('every continent has countries and they partition the dataset', () {
      var total = 0;
      for (final continent in Continent.values) {
        final inContinent = Countries.byContinent(continent);
        expect(inContinent, isNotEmpty, reason: '$continent has no countries');
        total += inContinent.length;
      }
      expect(total, Countries.all.length);
    });

    test('byContinent is name-sorted and unmodifiable', () {
      final africa = Countries.byContinent(Continent.africa);
      final names = africa.map((c) => c.name).toList();
      expect(names, orderedEquals(List.of(names)..sort()));
      expect(africa.every((c) => c.continent == Continent.africa), isTrue);
      expect(() => africa.clear(), throwsUnsupportedError);
    });

    test('nearly all countries have a dial code with leading +', () {
      final missing = Countries.all.where((c) => c.dialCode == null).toList();
      // Only uninhabited territories lack one (Antarctica, Heard Island).
      expect(missing.length, lessThanOrEqualTo(3));
      for (final c in Countries.all) {
        final dial = c.dialCode;
        if (dial != null) {
          expect(dial, matches(RegExp(r'^\+\d{1,4}$')), reason: c.alpha2);
        }
      }
    });

    test('list is sorted by English name', () {
      final names = Countries.all.map((c) => c.name).toList();
      final sorted = [...names]..sort();
      expect(names, sorted);
    });

    test('most countries have phone metadata consistent with lengths', () {
      var withMask = 0;
      for (final c in Countries.all) {
        final mask = c.phoneMask;
        if (mask == null) continue;
        withMask++;
        final digits = '#'.allMatches(mask).length;
        expect(digits, greaterThanOrEqualTo(c.phoneMinLength ?? digits),
            reason: '${c.alpha2} mask $mask shorter than min length');
        expect(digits, lessThanOrEqualTo(c.phoneMaxLength ?? digits),
            reason: '${c.alpha2} mask $mask longer than max length');
        expect(c.phoneExample, isNotNull, reason: c.alpha2);
        expect(c.phoneExample!.length, digits,
            reason: '${c.alpha2} example does not fill mask $mask');
      }
      expect(withMask, greaterThanOrEqualTo(220));
    });
  });

  group('flagEmoji', () {
    test('emits regional indicator pairs', () {
      expect(Countries.byAlpha2('DZ')!.flagEmoji, '🇩🇿');
      expect(Countries.byAlpha2('US')!.flagEmoji, '🇺🇸');
    });

    test('returns plain text for non-A-Z alpha2 codes', () {
      expect(testCountry('X1').flagEmoji, 'X1');
      expect(testCountry('x1').flagEmoji, 'X1');
      expect(testCountry('XKX').flagEmoji, 'XKX');
    });
  });

  group('Country identity', () {
    test('equality and hashCode use alpha2 only', () {
      final a = testCountry('DZ', name: 'One');
      final b = testCountry('DZ', name: 'Two');
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a, Countries.byAlpha2('DZ'));
      expect(a, isNot(testCountry('US')));
      expect(a, isNot(equals(Object())));
    });

    test('toString shows code and name', () {
      expect(Countries.byAlpha2('DZ')!.toString(), 'Country(DZ, Algeria)');
    });
  });

  group('translations', () {
    tearDown(Countries.debugClearTranslations);

    test('nameIn falls back to English before any registration', () {
      expect(Countries.byAlpha2('DZ')!.nameIn('fr'), 'Algeria');
      expect(Countries.registeredTranslationLanguages, isEmpty);
    });

    test('nameIn returns registered translation with English fallback', () {
      registerCountryNamesFr();
      final dz = Countries.byAlpha2('DZ')!;
      expect(dz.nameIn('fr'), 'Algérie');
      expect(dz.nameIn('FR'), 'Algérie');
      expect(dz.nameIn('zz'), 'Algeria');
      expect(Countries.registeredTranslationLanguages, ['fr']);
    });

    test('re-registration replaces the earlier map', () {
      registerCountryNamesFr();
      Countries.registerTranslations('fr', const {'DZ': 'Custom'});
      final dz = Countries.byAlpha2('DZ')!;
      expect(dz.nameIn('fr'), 'Custom');
      // FR was in the first map but not the replacement: English fallback.
      expect(Countries.byAlpha2('FR')!.nameIn('fr'), 'France');
      expect(Countries.registeredTranslationLanguages, ['fr']);
    });

    test('registered maps are snapshots of the argument', () {
      final names = {'DZ': 'Algérie'};
      Countries.registerTranslations('fr', names);
      names['DZ'] = 'Mutated';
      expect(Countries.byAlpha2('DZ')!.nameIn('fr'), 'Algérie');
    });
  });

  group('lookups', () {
    test('byAlpha2 / byAlpha3 are case-insensitive', () {
      expect(Countries.byAlpha2('dz')!.name, 'Algeria');
      expect(Countries.byAlpha3('dza')!.name, 'Algeria');
      expect(Countries.byAlpha2('XX'), isNull);
    });

    test('byDialCode handles shared codes and missing +', () {
      final plusOne = Countries.byDialCode('+1');
      expect(plusOne.map((c) => c.alpha2), containsAll(['US', 'CA']));
      expect(Countries.byDialCode('213').single.alpha2, 'DZ');
      expect(Countries.byDialCode('1'), Countries.byDialCode('+1'));
    });

    test('byDialCode returns an empty unmodifiable list for unknown codes', () {
      expect(Countries.byDialCode('+99999'), isEmpty);
      expect(() => Countries.byDialCode('+1').clear(), throwsUnsupportedError);
    });

    test('byName is case-insensitive', () {
      expect(Countries.byName('algeria')!.alpha2, 'DZ');
      expect(Countries.byName('Atlantis'), isNull);
    });

    test('byCurrency is case-insensitive and returns users of the code', () {
      final euro = Countries.byCurrency('eur').map((c) => c.alpha2);
      expect(euro, containsAll(['DE', 'FR', 'ES']));
      expect(Countries.byCurrency('EUR').map((c) => c.alpha2), euro);
      // DZD is shared: Algeria plus Western Sahara.
      expect(Countries.byCurrency('DZD').map((c) => c.alpha2),
          containsAll(['DZ', 'EH']));
      expect(Countries.byCurrency('XYZ'), isEmpty);
      expect(() => Countries.byCurrency('EUR').clear(),
          throwsUnsupportedError);
    });

    test('search matches names, codes and dial codes', () {
      expect(Countries.search('alger').map((c) => c.alpha2), contains('DZ'));
      expect(Countries.search('dz').map((c) => c.alpha2), contains('DZ'));
      expect(Countries.search('dza').map((c) => c.alpha2), contains('DZ'));
      expect(Countries.search('+213').map((c) => c.alpha2), contains('DZ'));
      expect(Countries.search('213').map((c) => c.alpha2), contains('DZ'));
      expect(Countries.search(''), isEmpty);
    });

    test('search alpha codes match by equality, not substring', () {
      // 'cd' equals Congo's alpha2, but is only a substring of Chad's
      // alpha3 (TCD) — Chad must not match.
      final codes = Countries.search('cd').map((c) => c.alpha2);
      expect(codes, contains('CD'));
      expect(codes, isNot(contains('TD')));
    });

    test('search edge cases', () {
      expect(Countries.search('   '), isEmpty);
      expect(Countries.search('zzzzqq'), isEmpty);
      expect(() => Countries.search('alger').clear(), throwsUnsupportedError);
    });

    test('ofLocale resolves country code', () {
      expect(Countries.ofLocale(const Locale('fr', 'DZ'))!.alpha2, 'DZ');
      expect(Countries.ofLocale(const Locale('fr')), isNull);
    });

    // Countries.current reads the real PlatformDispatcher (not replaceable
    // via TestPlatformDispatcher), so assert consistency with ofLocale
    // rather than an environment-dependent country.
    testWidgets('current is consistent with the device locale', (tester) async {
      expect(() => Countries.current, returnsNormally);
      expect(
        Countries.current,
        Countries.ofLocale(PlatformDispatcher.instance.locale),
      );
    });
  });

  group('flag asset fallbacks', () {
    test('every ISO country maps to a bundled asset code', () {
      // Codes shipped by the flag set (both ISO and extras) — asset folders
      // hold these exact names; here we only check the fallback map targets
      // stay within ISO codes or known extras.
      for (final entry in kFlagAssetFallbacks.entries) {
        expect(Countries.byAlpha2(entry.key), isNotNull, reason: entry.key);
        final target = entry.value;
        final isExtra = SpecialFlags.codes.contains(target);
        expect(isExtra || Countries.byAlpha2(target) != null, isTrue,
            reason: target);
      }
    });
  });
}
