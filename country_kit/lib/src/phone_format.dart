import 'package:flutter/foundation.dart';

/// One way of displaying a country's national numbers.
///
/// Most countries have exactly one, but some (Germany, Austria, ...) format
/// differently depending on how the number starts — [leadingDigits] captures
/// that. Derived from libphonenumber's `numberFormat` metadata.
@immutable
class PhoneFormat {
  const PhoneFormat({required this.mask, this.leadingDigits});

  /// Display mask where `#` is one digit, e.g. `### ## ## ##`.
  final String mask;

  /// Regex source matched against the *start* of the national digits to
  /// decide whether this format applies (libphonenumber's last
  /// `leadingDigits` element, the as-you-type convention). Null applies to
  /// any number.
  final String? leadingDigits;

  @override
  bool operator ==(Object other) =>
      other is PhoneFormat &&
      other.mask == mask &&
      other.leadingDigits == leadingDigits;

  @override
  int get hashCode => Object.hash(mask, leadingDigits);

  @override
  String toString() => 'PhoneFormat($mask'
      '${leadingDigits == null ? '' : ', leading: $leadingDigits'})';
}

/// The format from [formats] that should render [digits]; null iff
/// [formats] is empty.
///
/// Picks the first format whose [PhoneFormat.leadingDigits] match a prefix
/// of [digits] *and* whose mask has capacity for all of them; failing that,
/// the first leading-digits match; failing that, `formats.first`. Digits too
/// short to satisfy any leading-digits pattern fall through to
/// `formats.first`, so early typing formats exactly like a single-mask
/// country.
PhoneFormat? selectPhoneFormat(List<PhoneFormat> formats, String digits) {
  if (formats.isEmpty) return null;
  if (digits.isEmpty) return formats.first;
  PhoneFormat? leadingMatch;
  for (final format in formats) {
    final ld = format.leadingDigits;
    if (ld != null && _leadingRegExp(ld).matchAsPrefix(digits) == null) {
      continue;
    }
    leadingMatch ??= format;
    if ('#'.allMatches(format.mask).length >= digits.length) return format;
  }
  return leadingMatch ?? formats.first;
}

// The selector runs on every keystroke; compile each pattern once.
final Map<String, RegExp> _leadingRegExpCache = {};
RegExp _leadingRegExp(String source) =>
    _leadingRegExpCache[source] ??= RegExp(source);

/// Outcome of a national phone number length check.
///
/// This is a *length* check, not a real-number check: it can tell you a
/// number is the wrong shape, never that it is a working line.
enum PhoneNumberValidity {
  /// No digits at all.
  empty,

  /// Fewer digits than the country's minimum.
  tooShort,

  /// More digits than the country's maximum.
  tooLong,

  /// Digit count is within range — or the country ships no length data.
  valid,
}

final RegExp _nonDigits = RegExp(r'[^0-9]');

/// Digits of [input] with everything else removed.
String digitsOnly(String input) => input.replaceAll(_nonDigits, '');

/// Formats [input] against a display [mask] where `#` stands for one digit.
///
/// Everything that is not a digit in [input] is discarded first, so it is
/// safe to pass an already-formatted number or a paste:
///
/// ```dart
/// formatNationalNumber('551234567', mask: '### ## ## ##'); // '551 23 45 67'
/// formatNationalNumber('(213) 555', mask: '(###) ###-####'); // '(213) 555'
/// ```
///
/// A null or empty [mask] returns the bare digits.
///
/// Separators are emitted lazily — a literal is written only once a digit
/// follows it, so 3 digits against `(###) ###-####` give `(213)` rather than
/// `(213) `. That keeps "position after the n-th digit" unambiguous, which is
/// what [PhoneInputFormatter] relies on to place the caret.
///
/// Digits beyond the mask's capacity are appended verbatim rather than
/// dropped: some countries have a `phoneMaxLength` larger than their mask,
/// and silently eating valid digits is worse than an imperfect display.
String formatNationalNumber(String input, {String? mask}) {
  final digits = digitsOnly(input);
  if (mask == null || mask.isEmpty) return digits;

  final buffer = StringBuffer();
  final pending = StringBuffer();
  var d = 0;
  for (var i = 0; i < mask.length; i++) {
    final ch = mask[i];
    if (ch == '#') {
      if (d >= digits.length) break;
      buffer.write(pending);
      pending.clear();
      buffer.write(digits[d]);
      d++;
    } else {
      pending.write(ch);
    }
  }
  if (d < digits.length) buffer.write(digits.substring(d));
  return buffer.toString();
}

/// Checks the digit count of [input] against [minLength] and [maxLength].
///
/// Non-digits are ignored, so a formatted number checks the same as a raw
/// one. When both bounds are null — 13 of the bundled countries have no
/// phone metadata — any non-empty input is reported [PhoneNumberValidity.valid]:
/// absent data cannot disprove a number.
PhoneNumberValidity validateNationalNumber(
  String input, {
  int? minLength,
  int? maxLength,
}) {
  final digits = digitsOnly(input);
  if (digits.isEmpty) return PhoneNumberValidity.empty;
  if (minLength != null && digits.length < minLength) {
    return PhoneNumberValidity.tooShort;
  }
  if (maxLength != null && digits.length > maxLength) {
    return PhoneNumberValidity.tooLong;
  }
  return PhoneNumberValidity.valid;
}
