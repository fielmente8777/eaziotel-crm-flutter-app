// ============================================================
// EMAIL ADDRESS HELPERS  (web: pages/EmailMarketing/emailUtils.js)
//   normalizeEmail      : " Hélène@Gmail.com " -> "helene@gmail.com"
//   cleanEmails         : valid + unique, and what could not be fixed
//   parseEmails         : "a@x.com, b@y.com; c@z.com" -> list
//   describeSendProblem : server error -> plain words for a failed email
// ============================================================

/// name@domain.tld in English letters only: what every mail server accepts.
/// (send.one.com rejects "hélène@..." with "501 5.1.3 Bad recipient address syntax".)
final RegExp emailPattern = RegExp(
  r"^[a-z0-9!#$%&'*+/=?^_`{|}~-]+(\.[a-z0-9!#$%&'*+/=?^_`{|}~-]+)*@"
  r'[a-z0-9]([a-z0-9-]*[a-z0-9])?(\.[a-z0-9]([a-z0-9-]*[a-z0-9])?)*\.[a-z]{2,}$',
  caseSensitive: false,
);

bool isValidEmail(String value) => emailPattern.hasMatch(value);

// accented letter -> plain letter (Dart has no Unicode NFKD, so a table)
const Map<String, String> _plain = {
  'à': 'a',
  'á': 'a',
  'â': 'a',
  'ã': 'a',
  'ä': 'a',
  'å': 'a',
  'ā': 'a',
  'ă': 'a',
  'ą': 'a',
  'ç': 'c',
  'ć': 'c',
  'č': 'c',
  'ĉ': 'c',
  'ċ': 'c',
  'ď': 'd',
  'đ': 'd',
  'ð': 'd',
  'è': 'e',
  'é': 'e',
  'ê': 'e',
  'ë': 'e',
  'ē': 'e',
  'ė': 'e',
  'ę': 'e',
  'ě': 'e',
  'ĕ': 'e',
  'ğ': 'g',
  'ĝ': 'g',
  'ġ': 'g',
  'ģ': 'g',
  'ĥ': 'h',
  'ħ': 'h',
  'ì': 'i',
  'í': 'i',
  'î': 'i',
  'ï': 'i',
  'ī': 'i',
  'į': 'i',
  'ı': 'i',
  'ĩ': 'i',
  'ĵ': 'j',
  'ķ': 'k',
  'ĺ': 'l',
  'ļ': 'l',
  'ľ': 'l',
  'ł': 'l',
  'ñ': 'n',
  'ń': 'n',
  'ň': 'n',
  'ņ': 'n',
  'ò': 'o',
  'ó': 'o',
  'ô': 'o',
  'õ': 'o',
  'ö': 'o',
  'ø': 'o',
  'ō': 'o',
  'ő': 'o',
  'ŕ': 'r',
  'ř': 'r',
  'ŗ': 'r',
  'ś': 's',
  'š': 's',
  'ş': 's',
  'ș': 's',
  'ŝ': 's',
  'ť': 't',
  'ţ': 't',
  'ț': 't',
  'ù': 'u',
  'ú': 'u',
  'û': 'u',
  'ü': 'u',
  'ū': 'u',
  'ů': 'u',
  'ű': 'u',
  'ų': 'u',
  'ũ': 'u',
  'ŵ': 'w',
  'ý': 'y',
  'ÿ': 'y',
  'ŷ': 'y',
  'ź': 'z',
  'ż': 'z',
  'ž': 'z',
  'ß': 'ss',
  'æ': 'ae',
  'œ': 'oe',
  'þ': 'th',
};

/// Lower case, no spaces / "mailto:" / <> / quotes, accents removed.
/// Check the result with [isValidEmail].
String normalizeEmail(Object? value) {
  var text = '${value ?? ''}'.toLowerCase().trim();
  if (text.startsWith('mailto:')) text = text.substring(7);
  final out = StringBuffer();
  for (final rune in text.runes) {
    final ch = String.fromCharCode(rune);
    if (RegExp(r'''[\s<>"']''').hasMatch(ch)) continue;
    // combining accents typed separately (e + ́)
    if (rune >= 0x0300 && rune <= 0x036F) continue;
    out.write(_plain[ch] ?? ch);
  }
  return out.toString();
}

/// Addresses ready to send (normalized, valid, unique) and the ones that
/// could not be fixed, as they were typed.
({List<String> valid, List<String> invalid}) cleanEmails(
  Iterable<Object?> list,
) {
  final valid = <String>{};
  final invalid = <String>[];
  for (final raw in list) {
    final email = normalizeEmail(raw);
    if (email.isEmpty) continue;
    if (isValidEmail(email)) {
      valid.add(email);
    } else {
      invalid.add('$raw'.trim());
    }
  }
  return (valid: valid.toList(), invalid: invalid);
}

/// "a@x.com, b@y.com; c@z.com" -> unique normalized addresses (not checked)
List<String> parseEmails(String value) => value
    .split(RegExp(r'[,\n;\s]+'))
    .map(normalizeEmail)
    .where((e) => e.isNotEmpty)
    .toSet()
    .toList();

// ============================================================
// FAILED EMAIL -> PLAIN WORDS (first match wins)
// ============================================================

class SendProblem {
  const SendProblem(this.title, this.hint);

  final String title;
  final String hint;
}

final List<(RegExp, SendProblem)> _problems = [
  (
    RegExp(
      r'5\.1\.3|bad recipient address|address syntax|invalid (email|address|recipient)|malformed',
      caseSensitive: false,
    ),
    const SendProblem(
      'Email address is not valid',
      'Check it for typos, spaces or accented letters (é, ñ, ç).',
    ),
  ),
  (
    RegExp(
      "5\\.1\\.1|user unknown|no such user|does ?n[o']t exist|unknown (user|recipient)|"
      'recipient (not found|rejected)|mailbox (unavailable|not found)|address rejected',
      caseSensitive: false,
    ),
    const SendProblem(
      "This email address doesn't exist",
      'Ask the guest for the right address, or remove it from your list.',
    ),
  ),
  (
    RegExp(
      "5\\.1\\.2|domain not found|host not found|no mx|enotfound|unrouteable|domain (does not|doesn't) exist",
      caseSensitive: false,
    ),
    const SendProblem(
      "The email domain doesn't exist",
      'The part after @ looks wrong (e.g. gmial.com instead of gmail.com).',
    ),
  ),
  (
    RegExp(
      r'5\.2\.2|mailbox (is )?full|quota|over ?quota|insufficient storage',
      caseSensitive: false,
    ),
    const SendProblem(
      "The guest's inbox is full",
      'They need to free up space. You can send again later.',
    ),
  ),
  // before "blocked": a failed login is also 5.7.x (535 5.7.8)
  (
    RegExp(
      r'535|eauth|authenticat|login|credentials|password',
      caseSensitive: false,
    ),
    const SendProblem(
      'Your sending mailbox could not sign in',
      'Check the sender email settings (password or app password).',
    ),
  ),
  (
    RegExp(
      r'spam|blocked|blacklist|block ?list|policy|reputation|5\.7\.\d|554',
      caseSensitive: false,
    ),
    const SendProblem(
      "Blocked by the guest's email provider",
      'Their provider treated this email as unwanted. Avoid spammy words and too many links.',
    ),
  ),
  (
    RegExp(
      r'^4\d\d|\b4\.\d\.\d|421|450|451|452|timeout|timed out|etimedout|econn|try again|temporar|rate limit|too many',
      caseSensitive: false,
    ),
    const SendProblem(
      'The email server was busy',
      'A temporary problem. Try sending to this guest again later.',
    ),
  ),
  (
    RegExp(
      r'unsubscrib|suppress|bounced before|previously bounced',
      caseSensitive: false,
    ),
    const SendProblem(
      "This guest can't receive campaigns",
      'They unsubscribed or their address bounced before.',
    ),
  ),
];

SendProblem describeSendProblem(String? error) {
  final text = error ?? '';
  for (final (pattern, problem) in _problems) {
    if (pattern.hasMatch(text)) return problem;
  }
  return const SendProblem(
    'The email could not be delivered',
    'Check the address and try again later.',
  );
}
