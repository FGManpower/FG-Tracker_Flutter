/// International phone number normalization and matching utility.
///
/// Replaces the legacy India-only (`+91` / last-10-digits) logic so contacts
/// from any country (7 to 15 digits, with or without `+`, `00` IDD prefix,
/// national trunk `0`, or separate `countryCode`) match reliably.
class ParsedPhone {
  /// Full digits including country code when known (e.g. `971501234567`),
  /// otherwise the cleaned national/local digits (e.g. `501234567`).
  final String canonical;

  /// Country calling code digits without `+` when explicitly known
  /// (e.g. `91`, `971`, `1`), or `null` if not present.
  final String? countryCode;

  /// National significant digits without country code or leading trunk `0`
  /// (e.g. `501234567`, `9876543210`).
  final String national;

  const ParsedPhone({
    required this.canonical,
    required this.countryCode,
    required this.national,
  });

  bool get isValid =>
      national.length >= 7 &&
      canonical.length >= 7 &&
      canonical.length <= 15;
}

class PhoneNormalizer {
  PhoneNormalizer._();

  static final RegExp _nonDigit = RegExp(r'[^0-9]');

  static const Set<String> _oneDigitCC = {'1', '7'};

  static const Set<String> _twoDigitCC = {
    '20', '27', '30', '31', '32', '33', '34', '36', '39',
    '40', '41', '43', '44', '45', '46', '47', '48', '49',
    '51', '52', '53', '54', '55', '56', '57', '58',
    '60', '61', '62', '63', '64', '65', '66',
    '81', '82', '84', '86',
    '90', '91', '92', '93', '94', '95', '98',
  };

  /// Strips a leading `0` national trunk prefix when present.
  static String _stripLeadingZeros(String digits) {
    int i = 0;
    while (i < digits.length && digits.codeUnitAt(i) == 48) {
      i++;
    }
    return i == 0 ? digits : digits.substring(i);
  }

  /// Extracts `(countryCode, national)` from an international digit string
  /// using the prefix-free ITU-T E.164 country calling code table.
  static ({String? cc, String national}) _splitInternational(String digits) {
    if (digits.length < 8) return (cc: null, national: digits);

    final c1 = digits.substring(0, 1);
    if (_oneDigitCC.contains(c1) && digits.length - 1 >= 7) {
      return (cc: c1, national: _stripLeadingZeros(digits.substring(1)));
    }

    if (digits.length >= 9) {
      final c2 = digits.substring(0, 2);
      if (_twoDigitCC.contains(c2) && digits.length - 2 >= 6) {
        return (cc: c2, national: _stripLeadingZeros(digits.substring(2)));
      }
    }

    if (digits.length >= 10) {
      final c3 = digits.substring(0, 3);
      if (digits.length - 3 >= 6) {
        return (cc: c3, national: _stripLeadingZeros(digits.substring(3)));
      }
    }

    return (cc: null, national: digits);
  }

  /// Parses [phone] (and optional separate [countryCode], e.g. `+971` or `971`)
  /// into canonical, countryCode, and national components.
  static ParsedPhone parse(String phone, {String? countryCode}) {
    final trimmed = phone.trim();
    if (trimmed.isEmpty) {
      return const ParsedPhone(canonical: '', countryCode: null, national: '');
    }

    final bool hasPlus = trimmed.startsWith('+');
    String digits = trimmed.replaceAll(_nonDigit, '');
    if (digits.isEmpty) {
      return const ParsedPhone(canonical: '', countryCode: null, national: '');
    }

    String? ccDigits = countryCode?.replaceAll(_nonDigit, '');
    if (ccDigits != null && ccDigits.isEmpty) ccDigits = null;

    // Explicit international prefix (`+` or `00...`)
    if (hasPlus || (digits.startsWith('00') && digits.length > 9)) {
      if (!hasPlus && digits.startsWith('00')) {
        digits = digits.substring(2);
      }
      final split = _splitInternational(digits);
      final cc = split.cc ?? ccDigits;
      final national = split.national;
      final canonical = cc != null ? '$cc$national' : national;
      return ParsedPhone(
        canonical: canonical,
        countryCode: cc,
        national: national,
      );
    }

    // Separate countryCode provided (e.g. from backend `countryCode` field)
    if (ccDigits != null) {
      String national = _stripLeadingZeros(digits);
      if (national.startsWith(ccDigits) &&
          national.length - ccDigits.length >= 7) {
        national = _stripLeadingZeros(national.substring(ccDigits.length));
      }
      return ParsedPhone(
        canonical: '$ccDigits$national',
        countryCode: ccDigits,
        national: national,
      );
    }

    // Leading `0` local/trunk format (e.g. `0501234567`, `09876543210`)
    if (digits.startsWith('0')) {
      final national = _stripLeadingZeros(digits);
      return ParsedPhone(
        canonical: national,
        countryCode: null,
        national: national,
      );
    }

    // Legacy 12-digit `91XXXXXXXXXX` stored without `+`
    if (digits.startsWith('91') && digits.length == 12) {
      final national = digits.substring(2);
      return ParsedPhone(
        canonical: digits,
        countryCode: '91',
        national: national,
      );
    }

    // Local/national or bare digits without `+`
    return ParsedPhone(
      canonical: digits,
      countryCode: null,
      national: digits,
    );
  }

  /// Normalizes [phone] into a canonical digit string (full international
  /// digits when country code is known, otherwise national digits).
  static String normalize(String phone, {String? countryCode}) {
    final parsed = parse(phone, countryCode: countryCode);
    return parsed.canonical;
  }

  /// Returns all lookup keys for [phone] so bare-digit sets (like
  /// `ContactService.getMobileNumbers`) can match both international and
  /// national representations.
  static List<String> lookupKeys(String phone, {String? countryCode}) {
    final parsed = parse(phone, countryCode: countryCode);
    if (!parsed.isValid) return const [];
    if (parsed.national != parsed.canonical && parsed.national.length >= 7) {
      return [parsed.canonical, parsed.national];
    }
    return [parsed.canonical];
  }

  /// Returns `true` when two parsed phone numbers represent the same number.
  ///
  /// - Exact `canonical` match always succeeds.
  /// - If both have an explicit `countryCode` and they differ, returns `false`
  ///   to prevent cross-country collisions (e.g. `+1 9876543210` vs `+91 9876543210`).
  /// - Otherwise, falls back to matching `national` digits (>= 7 digits).
  static bool isMatch(ParsedPhone a, ParsedPhone b) {
    if (!a.isValid || !b.isValid) return false;
    if (a.canonical == b.canonical) return true;
    if (a.countryCode != null &&
        b.countryCode != null &&
        a.countryCode != b.countryCode) {
      return false;
    }
    return a.national == b.national;
  }

  /// Convenience check for two raw phone strings.
  static bool numbersMatch(
    String? phoneA,
    String? phoneB, {
    String? countryCodeA,
    String? countryCodeB,
  }) {
    if (phoneA == null || phoneB == null) return false;
    return isMatch(
      parse(phoneA, countryCode: countryCodeA),
      parse(phoneB, countryCode: countryCodeB),
    );
  }

  /// Formats a phone number with its country code extension for display
  /// across the entire app (e.g. "+91 9876543210").
  static String formatDisplay(String? rawPhone, {String? countryCode}) {
    final trimmed = rawPhone?.trim() ?? '';
    if (trimmed.isEmpty) return '';

    final parsed = parse(trimmed, countryCode: countryCode);
    if (parsed.countryCode != null && parsed.national.isNotEmpty) {
      return '+${parsed.countryCode} ${parsed.national}';
    }
    if (parsed.national.length == 10) {
      return '+91 ${parsed.national}';
    }
    if (parsed.canonical.isNotEmpty) {
      return trimmed.startsWith('+') ? trimmed : '+${parsed.canonical}';
    }
    return trimmed;
  }
}
