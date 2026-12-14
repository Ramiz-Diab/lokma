const _arabicIndic = '٠١٢٣٤٥٦٧٨٩';
const _persian = '۰۱۲۳۴۵۶۷۸۹';

/// Converts Arabic-Indic and Persian digits to ASCII digits.
String asciiDigits(String s) {
  final b = StringBuffer();
  for (final ch in s.split('')) {
    final i = _arabicIndic.indexOf(ch);
    final j = _persian.indexOf(ch);
    b.write(
      i >= 0
          ? '$i'
          : j >= 0
          ? '$j'
          : ch,
    );
  }
  return b.toString();
}

/// Trims and lower-cases an email address, or null if it doesn't look like one.
String? normalizeEmail(String input) {
  final e = input.trim().toLowerCase();
  if (e.length > 254) return null;
  if (!RegExp(r'^[^\s@]+@[^\s@]+\.[a-z]{2,}$').hasMatch(e)) return null;
  return e;
}

/// Normalises an Israeli mobile number to E.164 (+9725XXXXXXXX), or null if invalid.
String? normalizeIsraeliMobile(String input) {
  var d = asciiDigits(input).replaceAll(RegExp(r'[\s\-().]'), '');
  if (d.startsWith('+972')) {
    d = d.substring(4);
  } else if (d.startsWith('00972')) {
    d = d.substring(5);
  } else if (d.startsWith('972')) {
    d = d.substring(3);
  }
  if (d.startsWith('0')) d = d.substring(1);
  if (!RegExp(r'^5\d{8}$').hasMatch(d)) return null;
  return '+972$d';
}

/// +972501234567 -> 050-1234567
String displayIsraeliMobile(String e164) {
  if (!e164.startsWith('+972') || e164.length != 13) return e164;
  final local = '0${e164.substring(4)}';
  return '${local.substring(0, 3)}-${local.substring(3)}';
}

/// Money is stored as integer agorot. 4500 -> "45 ₪", 4550 -> "45.50 ₪".
String formatShekels(int agorot) {
  final shekels = agorot ~/ 100;
  final rest = agorot % 100;
  return rest == 0
      ? '$shekels ₪'
      : '$shekels.${rest.toString().padLeft(2, '0')} ₪';
}
