import 'package:country_kit/country_kit.dart';
import 'package:country_kit/l10n/de.dart';
import 'package:country_kit/l10n/fr.dart';
import 'package:flutter_test/flutter_test.dart';

List<String> _codes(String query) =>
    Countries.search(query).map((c) => c.alpha2).toList();

void main() {
  group('foldDiacritics', () {
    test('leaves pure ASCII alone apart from case', () {
      expect(foldDiacritics(''), '');
      expect(foldDiacritics('PLAIN ascii 123'), 'plain ascii 123');
    });

    test('strips Latin diacritics', () {
      expect(foldDiacritics('Türkiye'), 'turkiye');
      expect(foldDiacritics('Algérie'), 'algerie');
      expect(foldDiacritics('España'), 'espana');
      expect(foldDiacritics('Việt Nam'), 'viet nam');
      expect(foldDiacritics('Azərbaycan'), 'azerbaycan');
    });

    test('expands ligatures', () {
      expect(foldDiacritics('æ'), 'ae');
      expect(foldDiacritics('ß'), 'ss');
      expect(foldDiacritics('ǅ'), 'dz');
      expect(foldDiacritics('Ǉ'), 'lj');
    });

    test('folds before lowercasing so U+0130 survives', () {
      // Dart lowercases `İ` to `i` + combining dot; folding first avoids it.
      expect(foldDiacritics('İ'), 'i');
      expect(foldDiacritics('İstanbul'), 'istanbul');
    });

    test('drops zero-width joiners and combining marks', () {
      expect(foldDiacritics('a‌b'), 'ab');
      expect(foldDiacritics('a‍b'), 'ab');
      expect(foldDiacritics('é'), 'e');
    });

    test('normalizes typographic punctuation', () {
      expect(foldDiacritics('Bahama’s'), "bahama's");
      expect(foldDiacritics('a—b'), 'a-b');
    });

    test('leaves non-Latin scripts unchanged', () {
      expect(foldDiacritics('日本'), '日本');
      expect(foldDiacritics('الجزائر'), 'الجزائر');
      // Cyrillic is still cased by the trailing toLowerCase().
      expect(foldDiacritics('Россия'), 'россия');
    });
  });

  group('search is diacritic-insensitive', () {
    test('unaccented queries match accented data', () {
      expect(_codes('espana'), contains('ES'));
      expect(_codes('turkiye'), contains('TR'));
      expect(_codes('viet nam'), contains('VN'));
      expect(_codes('azerbaycan'), contains('AZ'));
    });

    test('accented and uppercase queries work too', () {
      expect(_codes('Türkiye'), contains('TR'));
      expect(_codes('TÜRKIYE'), contains('TR'));
    });

    test('non-Latin queries still match native names', () {
      expect(_codes('الجزائر'), contains('DZ'));
      expect(_codes('日本'), contains('JP'));
    });
  });

  group('registered translations feed search', () {
    tearDown(Countries.debugClearTranslations);

    test('translated names match only while their language is registered', () {
      // Cold: no registered languages, so French exonyms miss. (Names like
      // 'deutschland' would still match — that's Germany's *native* name.)
      expect(_codes('algerie'), isNot(contains('DZ')));
      expect(_codes('allemagne'), isNot(contains('DE')));

      registerCountryNamesFr();
      registerCountryNamesDe();
      // Index rebuilds lazily on the next search call.
      expect(_codes('algerie'), contains('DZ'));
      expect(_codes('Algérie'), contains('DZ'));
      expect(_codes('allemagne'), contains('DE'));
      expect(_codes('algerien'), contains('DZ')); // German for Algeria

      Countries.debugClearTranslations();
      expect(_codes('algerie'), isNot(contains('DZ')));
      expect(_codes('allemagne'), isNot(contains('DE')));
    });
  });

  group('search ranks by relevance', () {
    test('exact alpha-2 wins', () {
      expect(_codes('US').first, 'US');
      expect(_codes('DZ').first, 'DZ');
    });

    test('exact alpha-3 wins', () {
      expect(_codes('DZA').first, 'DZ');
    });

    test('exact dial code outranks partial dial matches', () {
      expect(_codes('213').first, 'DZ');
      expect(_codes('+213').first, 'DZ');
    });

    test('name prefix outranks mid-name and word-start matches', () {
      final ind = _codes('ind');
      expect(ind.first, 'IN');
      // British Indian Ocean Territory is a word-start match, so it must
      // come after India and Indonesia.
      expect(ind.indexOf('IN'), lessThan(ind.indexOf('IO')));
      expect(ind.indexOf('ID'), lessThan(ind.indexOf('IO')));
    });

    test('word-start matches are found at all', () {
      expect(_codes('guinea'), contains('PG'));
      expect(_codes('states'), contains('US'));
    });

    test('ordering is stable across calls', () {
      final a = _codes('a');
      final b = _codes('a');
      final c = _codes('a');
      expect(b, orderedEquals(a));
      expect(c, orderedEquals(a));
    });

    test('ties inside a band break alphabetically', () {
      // Every result here is a plain name-prefix match (band 80).
      final united = Countries.search('united').map((c) => c.name).toList();
      expect(united, orderedEquals(List.of(united)..sort()));
    });
  });

  group('search preserves existing semantics', () {
    test('empty and whitespace queries return nothing', () {
      expect(Countries.search(''), isEmpty);
      expect(Countries.search('   '), isEmpty);
    });

    test('no match returns empty', () {
      expect(Countries.search('zzzzqq'), isEmpty);
    });

    test('alpha codes match by equality, not substring', () {
      // 'cd' is an alpha-2; it must not also drag in TD, CDN-like codes etc.
      expect(_codes('cd'), contains('CD'));
      expect(_codes('cd'), isNot(contains('TD')));
    });

    test('result is unmodifiable', () {
      expect(() => Countries.search('a').clear(), throwsUnsupportedError);
    });
  });

  group('common alternate names', () {
    test('resolve to the expected country', () {
      expect(_codes('burma'), contains('MM'));
      expect(_codes('czech republic'), contains('CZ'));
      expect(_codes('england'), contains('GB'));
      expect(_codes('great britain'), contains('GB'));
      expect(_codes('britain'), contains('GB'));
      expect(_codes('persia'), contains('IR'));
      expect(_codes('east timor'), contains('TL'));
      expect(_codes('usa'), contains('US'));
      // 'American Samoa' is a name-prefix match and legitimately outranks
      // the US alias band; the alias only has to make the US findable.
      expect(_codes('america'), contains('US'));
    });

    test('English exonyms resolve without any registered language', () {
      expect(_codes('holland'), contains('NL'));
      expect(_codes('swaziland'), contains('SZ'));
      expect(_codes('uae'), contains('AE'));
      expect(_codes('falklands'), contains('FK'));
      expect(_codes('turkey'), contains('TR'));
    });
  });

  group('special flags never leak into country search', () {
    test('subdivision names return no country', () {
      for (final query in ['scotland', 'euskadi', 'saltire', 'trinacria']) {
        for (final c in Countries.search(query)) {
          expect(Countries.all, contains(c), reason: query);
          expect(c.alpha2, isNot(contains('-')), reason: query);
        }
      }
      expect(Countries.search('scotland'), isEmpty);
    });

    test('every result of any query is an ISO country', () {
      for (final c in Countries.search('union')) {
        expect(Countries.all, contains(c));
      }
    });
  });
}
