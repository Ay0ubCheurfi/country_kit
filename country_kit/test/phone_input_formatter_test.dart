import 'package:country_kit/country_kit.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _formatter = PhoneInputFormatter(mask: '(###) ###-####', maxDigits: 10);

TextEditingValue _value(String text, int offset) => TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: offset),
    );

/// Applies [formatter] to a transition, returning `(text, caretOffset)`.
(String, int) _apply(
  PhoneInputFormatter formatter,
  TextEditingValue oldValue,
  TextEditingValue newValue,
) {
  final out = formatter.formatEditUpdate(oldValue, newValue);
  return (out.text, out.selection.baseOffset);
}

void main() {
  group('typing', () {
    test('appending digits keeps the caret at the end', () {
      // Each step is what the engine hands us after one keystroke.
      final steps = <(String, int, String, int)>[
        ('', 0, '2', 1),
        ('(2', 2, '(21', 3),
        ('(21', 3, '(213', 4),
        ('(213', 4, '(2135', 5),
        ('(213) 5', 7, '(213) 55', 8),
        ('(213) 55', 8, '(213) 555', 9),
        ('(213) 555', 9, '(213) 5551', 10),
      ];
      final expected = <(String, int)>[
        ('(2', 2),
        ('(21', 3),
        ('(213', 4),
        ('(213) 5', 7),
        ('(213) 55', 8),
        ('(213) 555', 9),
        ('(213) 555-1', 11),
      ];
      for (var i = 0; i < steps.length; i++) {
        final (oldText, oldOffset, newText, newOffset) = steps[i];
        expect(
          _apply(_formatter, _value(oldText, oldOffset),
              _value(newText, newOffset)),
          expected[i],
          reason: 'step $i: "$oldText" -> "$newText"',
        );
      }
    });

    test('inserting mid-string keeps the caret after the typed digit', () {
      // '(213) 555-1234' with the caret after the 5th digit; type '9'.
      final result = _apply(
        _formatter,
        _value('(213) 555-1234', 8),
        _value('(213) 5595-1234', 9),
      );
      expect(result, ('(213) 559-5123', 9));
    });
  });

  group('deleting', () {
    test('backspacing a separator removes the digit before it', () {
      // Deleting ')' leaves the digit string untouched, so a naive reformat
      // would restore it and the keypress would appear to do nothing.
      final result = _apply(
        _formatter,
        _value('(213) 555', 5),
        _value('(213 555', 4),
      );
      expect(result, ('(215) 55', 3));
    });

    test('backspacing a digit behaves normally', () {
      final result = _apply(
        _formatter,
        _value('(213) 555', 9),
        _value('(213) 55', 8),
      );
      expect(result, ('(213) 55', 8));
    });

    test('a multi-character replacement never eats a digit', () {
      // Text shrinks by 2 while the digit string is unchanged; the
      // one-character guard must keep the separator branch from firing.
      final result = _apply(
        _formatter,
        _value('(213) 555', 9),
        _value('(213555', 5),
      );
      expect(result.$1, '(213) 555');
      expect(digitsOnly(result.$1).length, 6);
    });
  });

  group('pasting', () {
    test('an international number is flattened and capped', () {
      final result = _apply(
        _formatter,
        _value('', 0),
        _value('+1 (213) 555-1234', 17),
      );
      expect(result, ('(121) 355-5123', 14));
    });

    test('an already-formatted national number round-trips', () {
      final result = _apply(
        _formatter,
        _value('', 0),
        _value('(213) 555-1234', 14),
      );
      expect(result, ('(213) 555-1234', 14));
    });
  });

  group('edge cases', () {
    test('an unset selection puts the caret at the end', () {
      final result = _formatter.formatEditUpdate(
        _value('', 0),
        const TextEditingValue(
          text: '213555',
          selection: TextSelection.collapsed(offset: -1),
        ),
      );
      expect(result.text, '(213) 555');
      expect(result.selection.baseOffset, 9);
    });

    test('with no mask and no cap it is a no-op', () {
      const noop = PhoneInputFormatter();
      final input = _value('anything at all', 3);
      expect(noop.formatEditUpdate(_value('', 0), input), input);
    });

    test('a cap with no mask still truncates', () {
      const capped = PhoneInputFormatter(maxDigits: 4);
      final result = _apply(capped, _value('', 0), _value('123456789', 9));
      expect(result, ('1234', 4));
    });

    test('composing region is always cleared', () {
      final out = _formatter.formatEditUpdate(
        _value('', 0),
        const TextEditingValue(
          text: '213',
          selection: TextSelection.collapsed(offset: 3),
          composing: TextRange(start: 0, end: 3),
        ),
      );
      expect(out.composing, TextRange.empty);
    });
  });

  group('forCountry', () {
    test('picks up the country mask and max length', () {
      final us = PhoneInputFormatter.forCountry(Countries.byAlpha2('US')!);
      expect(us.mask, '(###) ###-####');
      expect(us.maxDigits, 10);

      final dz = PhoneInputFormatter.forCountry(Countries.byAlpha2('DZ')!);
      expect(dz.mask, '### ## ## ##');
      expect(dz.maxDigits, 9);
    });

    test('formats that country example end to end', () {
      final dz = PhoneInputFormatter.forCountry(Countries.byAlpha2('DZ')!);
      final result = _apply(dz, _value('', 0), _value('551234567', 9));
      expect(result.$1, '551 23 45 67');
    });

    test('exposes the country format list', () {
      final de = PhoneInputFormatter.forCountry(Countries.byAlpha2('DE')!);
      expect(de.formats, Countries.byAlpha2('DE')!.phoneFormats);
      expect(de.mask, de.formats.first.mask);
    });
  });

  group('selectPhoneFormat', () {
    const twoDigit = PhoneFormat(mask: '## ##', leadingDigits: '1');
    const threeDigit = PhoneFormat(mask: '### ###', leadingDigits: '[2-5]');
    const catchAll = PhoneFormat(mask: '########');
    const formats = [twoDigit, threeDigit, catchAll];

    test('empty list yields null, empty digits yield the first format', () {
      expect(selectPhoneFormat(const [], '123'), isNull);
      expect(selectPhoneFormat(formats, ''), twoDigit);
    });

    test('leading digits pick the format', () {
      expect(selectPhoneFormat(formats, '12'), twoDigit);
      expect(selectPhoneFormat(formats, '34'), threeDigit);
    });

    test('digits matching no leading pattern fall back to the first format',
        () {
      expect(
          selectPhoneFormat(const [twoDigit, threeDigit], '99'), twoDigit);
    });

    test('overflow promotes to a format with enough capacity', () {
      // '1' matches twoDigit, but 5 digits exceed its 4 slots; catchAll
      // also applies (null leading) and has room.
      expect(selectPhoneFormat(formats, '12345'), catchAll);
      // With no roomier match the first leading-digits match wins.
      expect(selectPhoneFormat(const [twoDigit, threeDigit], '12345'),
          twoDigit);
    });
  });

  group('format switching while typing', () {
    // Swiss-style: 07x mobile gets one grouping, everything else another.
    const formatter = PhoneInputFormatter(
      formats: [
        PhoneFormat(mask: '## ### ## ##', leadingDigits: '7'),
        PhoneFormat(mask: '### ## ## ##', leadingDigits: '[1-6]'),
      ],
      maxDigits: 9,
    );

    test('reformats when the leading digit decides the format', () {
      expect(_apply(formatter, _value('', 0), _value('7', 1)), ('7', 1));
      expect(_apply(formatter, _value('7', 1), _value('79', 2)), ('79', 2));
      expect(
          _apply(formatter, _value('79', 2), _value('798', 3)), ('79 8', 4));
      expect(_apply(formatter, _value('', 0), _value('791234567', 9)),
          ('79 123 45 67', 12));
      expect(_apply(formatter, _value('', 0), _value('211234567', 9)),
          ('211 23 45 67', 12));
    });

    test('a real multi-format country formats non-example numbers sanely',
        () {
      final multi = Countries.all
          .firstWhere((c) => c.phoneFormats.length > 1);
      final formatter = PhoneInputFormatter.forCountry(multi);
      // Whatever the number, output must preserve every accepted digit.
      const digits = '123456789';
      final (text, _) =
          _apply(formatter, _value('', 0), _value(digits, digits.length));
      final max = multi.phoneMaxLength;
      final accepted = (max != null && max < digits.length)
          ? digits.substring(0, max)
          : digits;
      expect(text.replaceAll(RegExp(r'[^0-9]'), ''), accepted);
    });
  });
}
