import 'package:country_kit/country_kit.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_country.dart';

const _nanp = '(###) ###-####';

void main() {
  group('formatNationalNumber', () {
    test('emits separators lazily as digits arrive', () {
      expect(formatNationalNumber('', mask: _nanp), '');
      expect(formatNationalNumber('2', mask: _nanp), '(2');
      expect(formatNationalNumber('213', mask: _nanp), '(213');
      expect(formatNationalNumber('2135', mask: _nanp), '(213) 5');
      expect(formatNationalNumber('213555', mask: _nanp), '(213) 555');
      expect(formatNationalNumber('2135551', mask: _nanp), '(213) 555-1');
      expect(formatNationalNumber('2135551234', mask: _nanp), '(213) 555-1234');
    });

    test('never leaves a trailing separator', () {
      for (var n = 1; n <= 10; n++) {
        final out =
            formatNationalNumber('1234567890'.substring(0, n), mask: _nanp);
        expect(RegExp(r'[0-9]$').hasMatch(out), isTrue,
            reason: '$n digits produced "$out"');
      }
    });

    test('appends overflow digits rather than dropping them', () {
      expect(formatNationalNumber('213555123499', mask: _nanp),
          '(213) 555-123499');
    });

    test('null or empty mask returns bare digits', () {
      expect(formatNationalNumber('551234567'), '551234567');
      expect(formatNationalNumber('551234567', mask: ''), '551234567');
    });

    test('ignores non-digits in the input', () {
      expect(formatNationalNumber('+1 (213) 555-1234', mask: _nanp),
          formatNationalNumber('12135551234', mask: _nanp));
      expect(formatNationalNumber('abc213def', mask: _nanp), '(213');
    });

    test('is idempotent', () {
      const raw = '2135551234';
      final once = formatNationalNumber(raw, mask: _nanp);
      expect(formatNationalNumber(once, mask: _nanp), once);
    });

    test('every bundled mask formats its own example number cleanly', () {
      final withMask = Countries.all
          .where((c) => c.phoneMask != null && c.phoneExample != null);
      expect(withMask, isNotEmpty);
      final allowed = RegExp(r'^[0-9 ()\-.]+$');
      for (final c in withMask) {
        final out = formatNationalNumber(c.phoneExample!, mask: c.phoneMask);
        expect(digitsOnly(out).length, c.phoneExample!.length,
            reason: '${c.alpha2} lost or gained digits');
        expect(allowed.hasMatch(out), isTrue,
            reason: '${c.alpha2} produced unexpected characters: "$out"');
        expect(RegExp(r'[0-9]$').hasMatch(out), isTrue,
            reason: '${c.alpha2} ends with a separator: "$out"');
      }
    });

    test('every bundled PhoneFormat is well-formed', () {
      final maskShape = RegExp(r'^[#\s()\-.]+$');
      var multi = 0;
      for (final c in Countries.all) {
        expect(c.hasPhoneFormat, c.phoneFormats.isNotEmpty);
        if (c.phoneFormats.length > 1) multi++;
        expect(c.phoneMask,
            c.phoneFormats.isEmpty ? isNull : c.phoneFormats.first.mask);
        for (final f in c.phoneFormats) {
          expect(maskShape.hasMatch(f.mask), isTrue,
              reason: '${c.alpha2} mask "${f.mask}"');
          final ld = f.leadingDigits;
          if (ld != null) {
            expect(() => RegExp(ld), returnsNormally,
                reason: '${c.alpha2} leadingDigits "$ld"');
          }
        }
        // The selector must reproduce the default mask for the example.
        final example = c.phoneExample;
        if (example != null && c.hasPhoneFormat) {
          expect(c.formatPhoneNumber(example),
              formatNationalNumber(example, mask: c.phoneMask),
              reason: '${c.alpha2} example routed to a different format');
        }
      }
      // The dataset genuinely contains multi-format countries.
      expect(multi, greaterThan(50));
    });
  });

  group('validateNationalNumber', () {
    test('reports each outcome', () {
      expect(validateNationalNumber(''), PhoneNumberValidity.empty);
      expect(validateNationalNumber('   '), PhoneNumberValidity.empty);
      expect(validateNationalNumber('123', minLength: 5, maxLength: 9),
          PhoneNumberValidity.tooShort);
      expect(validateNationalNumber('1234567890', minLength: 5, maxLength: 9),
          PhoneNumberValidity.tooLong);
      expect(validateNationalNumber('123456', minLength: 5, maxLength: 9),
          PhoneNumberValidity.valid);
    });

    test('no metadata means any non-empty input is valid', () {
      expect(validateNationalNumber('7'), PhoneNumberValidity.valid);
    });

    test('ignores formatting characters', () {
      expect(
          validateNationalNumber('(213) 555-1234',
              minLength: 10, maxLength: 10),
          PhoneNumberValidity.valid);
    });
  });

  group('Country delegates', () {
    test('formatPhoneNumber uses the country mask', () {
      final dz = Countries.byAlpha2('DZ')!;
      expect(dz.phoneMask, '### ## ## ##');
      expect(dz.formatPhoneNumber('551234567'), '551 23 45 67');
      expect(dz.hasPhoneFormat, isTrue);
    });

    test('validatePhoneNumber uses the country lengths', () {
      final dz = Countries.byAlpha2('DZ')!;
      expect(
          dz.validatePhoneNumber(dz.phoneExample!), PhoneNumberValidity.valid);
      expect(dz.validatePhoneNumber('55'), PhoneNumberValidity.tooShort);
      expect(
          dz.validatePhoneNumber('5512345678901'), PhoneNumberValidity.tooLong);
    });

    test('a country without phone data still behaves', () {
      final bare = testCountry('X1');
      expect(bare.hasPhoneFormat, isFalse);
      expect(bare.formatPhoneNumber('1234'), '1234');
      expect(bare.validatePhoneNumber('1234'), PhoneNumberValidity.valid);
      expect(bare.validatePhoneNumber(''), PhoneNumberValidity.empty);
    });
  });
}
