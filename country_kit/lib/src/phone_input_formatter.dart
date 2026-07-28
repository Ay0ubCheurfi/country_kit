import 'package:flutter/services.dart';

import 'country.dart';
import 'phone_format.dart';

/// Formats a national phone number as the user types.
///
/// ```dart
/// TextField(
///   keyboardType: TextInputType.phone,
///   inputFormatters: [PhoneInputFormatter.forCountry(country)],
/// )
/// ```
///
/// Handles typing mid-string, backspacing over a separator, and pasting an
/// already-formatted number. It does **not** strip a leading international
/// dial code from a paste: whether a leading `1` is the country code or a
/// subscriber digit is genuinely ambiguous, and guessing wrong silently
/// corrupts input. Strip it yourself before setting the field if you need to.
class PhoneInputFormatter extends TextInputFormatter {
  /// Formats against [mask] (or, when given, the [formats] list — the
  /// matching format is re-selected as the user types), capping input at
  /// [maxDigits] digits. With everything null/empty the formatter is a
  /// no-op.
  const PhoneInputFormatter({this.mask, this.formats = const [], this.maxDigits});

  /// Formats using [country]'s phone metadata.
  PhoneInputFormatter.forCountry(Country country)
      : mask = country.phoneMask,
        formats = country.phoneFormats,
        // phoneMaxLength, not the mask's '#' count: some masks are shorter
        // than the country's real maximum.
        maxDigits = country.phoneMaxLength;

  /// Display mask where `#` is one digit, e.g. `### ## ## ##`.
  /// Fallback when [formats] is empty.
  final String? mask;

  /// Candidate formats; the one whose leading digits match the current
  /// input is applied (see [selectPhoneFormat]). Takes precedence over
  /// [mask] when non-empty.
  final List<PhoneFormat> formats;

  /// Maximum number of digits accepted. Null means no cap.
  final int? maxDigits;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (mask == null && formats.isEmpty && maxDigits == null) return newValue;

    var digits = digitsOnly(newValue.text);
    final oldDigits = digitsOnly(oldValue.text);

    // Work in digit space: "how many digits precede the caret" is the only
    // position that survives separators being inserted or removed.
    final rawEnd = newValue.selection.end;
    var caret = rawEnd < 0
        ? digits.length
        : _countDigits(newValue.text, rawEnd.clamp(0, newValue.text.length));

    // Backspace that landed on a separator leaves the digits unchanged, so a
    // plain reformat would put the separator straight back and the keypress
    // would appear to do nothing. Delete the digit before it instead.
    // The one-character and collapsed guards keep this from firing on a
    // select-and-replace that happens to preserve the digit string.
    final deletedOneChar = oldValue.text.length - newValue.text.length == 1;
    if (deletedOneChar &&
        newValue.selection.isCollapsed &&
        digits == oldDigits &&
        caret > 0) {
      digits = digits.substring(0, caret - 1) + digits.substring(caret);
      caret -= 1;
    }

    final max = maxDigits;
    if (max != null && digits.length > max) {
      digits = digits.substring(0, max);
      if (caret > max) caret = max;
    }

    final text = formatNationalNumber(digits,
        mask: selectPhoneFormat(formats, digits)?.mask ?? mask);
    return TextEditingValue(
      text: text,
      selection:
          TextSelection.collapsed(offset: _offsetAfterDigit(text, caret)),
      composing: TextRange.empty,
    );
  }

  /// Number of digits in the first [end] characters of [text].
  static int _countDigits(String text, int end) {
    var n = 0;
    for (var i = 0; i < end; i++) {
      final c = text.codeUnitAt(i);
      if (c >= 0x30 && c <= 0x39) n++;
    }
    return n;
  }

  /// Character offset just past the [n]-th digit of [text].
  ///
  /// Unambiguous only because [formatNationalNumber] emits separators lazily:
  /// with eager trailing literals this offset would land inside a trailing
  /// `) ` run and the caret would jump backwards at every group boundary.
  static int _offsetAfterDigit(String text, int n) {
    if (n <= 0) return 0;
    var seen = 0;
    for (var i = 0; i < text.length; i++) {
      final c = text.codeUnitAt(i);
      if (c >= 0x30 && c <= 0x39) {
        seen++;
        if (seen == n) return i + 1;
      }
    }
    return text.length;
  }
}
