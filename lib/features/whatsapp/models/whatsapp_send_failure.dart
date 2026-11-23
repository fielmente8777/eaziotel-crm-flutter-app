// ============================================================
// WHY A WHATSAPP MESSAGE FAILED (web: WhatsApp/sendFailure.js)
//
// Meta's reason, saved on the message by gian (from origin/main 9326813):
//   "failure": {"code": 131042, "title", "message", "details"}
// Older failed messages have no failure: shown as plain "Not sent."
// canRetry = false: sending again can't work until something else changes.
// ============================================================

class WhatsappSendFailure {
  const WhatsappSendFailure({this.text = '', this.canRetry = true});

  /// Empty when Meta gave no reason
  final String text;
  final bool canRetry;

  static const _reasons = {
    130429: WhatsappSendFailure(
      text: 'Too many messages are being sent. Wait a few minutes.',
    ),
    131026: WhatsappSendFailure(
      text:
          "This number can't receive this message. It may not be on WhatsApp.",
    ),
    131031: WhatsappSendFailure(
      text: 'This WhatsApp account is locked. Contact your admin.',
      canRetry: false,
    ),
    // retry allowed (web hides it): it is the only way to send this message
    // again once the billing is fixed
    131042: WhatsappSendFailure(
      text: 'WhatsApp billing issue on this account. Contact your admin.',
    ),
    131047: WhatsappSendFailure(
      text: 'The 24-hour window has closed. Send an approved template instead.',
      canRetry: false,
    ),
    131048: WhatsappSendFailure(
      text:
          'WhatsApp limited this number because of spam reports. Contact your admin.',
      canRetry: false,
    ),
    131049: WhatsappSendFailure(
      text: 'WhatsApp limited marketing messages to this person for now.',
      canRetry: false,
    ),
    131050: WhatsappSendFailure(
      text: 'This person has stopped marketing messages.',
      canRetry: false,
    ),
    131056: WhatsappSendFailure(
      text: 'Too many messages to this number. Wait a while first.',
    ),
  };

  factory WhatsappSendFailure.fromJson(dynamic failure) {
    if (failure is! Map) return const WhatsappSendFailure();

    final known = _reasons[int.tryParse('${failure['code']}')];
    if (known != null) return known;

    String str(String key) => failure[key]?.toString().trim() ?? '';
    return WhatsappSendFailure(
      text: str('title').isNotEmpty ? str('title') : str('message'),
    );
  }
}

/// A template in the shape the server saves it, for a message that is only on
/// the phone so far: Try again sends the template, not its text.
Map<String, dynamic> whatsappTemplateRaw({
  required String name,
  required String language,
  List<String> params = const [],
  List<String> headerParams = const [],
}) {
  List<Map<String, String>> parameters(List<String> values) => [
    for (final value in values) {'type': 'text', 'text': value},
  ];

  return {
    'template': {
      'template': {
        'name': name,
        'language': {'code': language},
        'components': [
          if (headerParams.isNotEmpty)
            {'type': 'header', 'parameters': parameters(headerParams)},
          {'type': 'body', 'parameters': parameters(params)},
        ],
      },
    },
  };
}
