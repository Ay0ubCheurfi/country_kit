import 'package:country_kit/country_kit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('data integrity', () {
    test('codes are unique', () {
      final codes = SpecialFlags.flags.map((f) => f.code);
      expect(codes.toSet().length, codes.length);
    });

    test('names are unique and non-empty', () {
      final names = SpecialFlags.flags.map((f) => f.name);
      expect(names.toSet().length, names.length);
      for (final name in names) {
        expect(name, isNotEmpty);
      }
    });

    test('codes matches flags', () {
      expect(
        SpecialFlags.codes,
        SpecialFlags.flags.map((f) => f.code).toList(),
      );
    });

    test('every parentCode resolves to an ISO country', () {
      for (final flag in SpecialFlags.flags) {
        final parent = flag.parentCode;
        if (parent == null) continue;
        expect(Countries.byAlpha2(parent), isNotNull,
            reason: '${flag.code} parent $parent');
      }
    });

    test('flags is sorted by English name', () {
      final names = [for (final f in SpecialFlags.flags) f.name];
      final sorted = [...names]..sort();
      // Search ties break by position in this list, so the sort is a hard
      // invariant, not cosmetics.
      expect(names, sorted);
    });

    test('no code collides with an ISO alpha-2 code', () {
      for (final flag in SpecialFlags.flags) {
        expect(Countries.byAlpha2(flag.code), isNull, reason: flag.code);
      }
    });

    test('equality and hashCode follow code', () {
      const a = SpecialFlag(code: 'GB-SCT', name: 'Scotland');
      final b = SpecialFlags.byCode('GB-SCT');
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect('$a', 'SpecialFlag(GB-SCT, Scotland)');
    });
  });

  group('byCode', () {
    test('is case-insensitive', () {
      expect(SpecialFlags.byCode('gb-sct')?.name, 'Scotland');
      expect(SpecialFlags.byCode('GB-SCT')?.name, 'Scotland');
      expect(SpecialFlags.byCode('eu')?.name, 'European Union');
    });

    test('returns null for ISO country codes and unknowns', () {
      expect(SpecialFlags.byCode('DZ'), isNull);
      expect(SpecialFlags.byCode('BQ'), isNull);
      expect(SpecialFlags.byCode('ZZ-ZZZ'), isNull);
    });
  });

  group('byCountry', () {
    test('GB has exactly Scotland, Wales and Orkney', () {
      final codes = SpecialFlags.byCountry('GB').map((f) => f.code);
      expect(
        codes,
        unorderedEquals(['GB-SCT', 'GB-WLS', 'GB-ORK']),
      );
    });

    test('is case-insensitive', () {
      expect(SpecialFlags.byCountry('gb'), SpecialFlags.byCountry('GB'));
    });

    test('MP owns the US-MP asset', () {
      expect(SpecialFlags.byCountry('MP').single.code, 'US-MP');
    });

    test('is empty for countries without special flags', () {
      expect(SpecialFlags.byCountry('DZ'), isEmpty);
    });

    test('results are unmodifiable', () {
      expect(
        () => SpecialFlags.byCountry('GB').clear(),
        throwsUnsupportedError,
      );
    });

    test('Country.specialFlags delegates to byCountry', () {
      final gb = Countries.byAlpha2('GB')!;
      expect(gb.specialFlags, SpecialFlags.byCountry('GB'));
      expect(Countries.byAlpha2('DZ')!.specialFlags, isEmpty);
    });
  });

  group('search', () {
    test('finds Scotland by name', () {
      expect(SpecialFlags.search('scotland').first.code, 'GB-SCT');
    });

    test('finds by native name', () {
      expect(SpecialFlags.search('alba').first.code, 'GB-SCT');
      expect(SpecialFlags.search('cymru').first.code, 'GB-WLS');
    });

    test('finds by alias', () {
      expect(SpecialFlags.search('euskadi').first.code, 'ES-BV');
      expect(SpecialFlags.search('pais vasco').first.code, 'ES-BV');
      expect(SpecialFlags.search('saltire').first.code, 'GB-SCT');
      expect(SpecialFlags.search('statia').first.code, 'BQ-SE');
    });

    test('is diacritic-insensitive', () {
      expect(SpecialFlags.search('acores').first.code, 'PT-20');
      expect(SpecialFlags.search('galapagos').first.code, 'EC-W');
    });

    test('exact code outranks everything', () {
      expect(SpecialFlags.search('GB-SCT').first.code, 'GB-SCT');
      expect(SpecialFlags.search('ic').first.code, 'IC');
    });

    test('empty and whitespace queries return empty', () {
      expect(SpecialFlags.search(''), isEmpty);
      expect(SpecialFlags.search('   '), isEmpty);
    });

    test('results are unmodifiable and stable across calls', () {
      final first = SpecialFlags.search('island');
      expect(first, isNotEmpty);
      expect(() => first.clear(), throwsUnsupportedError);
      expect(SpecialFlags.search('island'), first);
      expect(SpecialFlags.search('island'), first);
    });
  });
}
