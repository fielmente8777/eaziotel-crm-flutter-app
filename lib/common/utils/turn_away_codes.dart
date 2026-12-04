// Turn away codes, same list and labels as the web (data/constant.js
// TURN_AWAY_CODES / turnAwayLabel).

typedef TurnAwayCode = ({String code, String meaning});

const List<TurnAwayCode> turnAwayCodes = [
  (code: 'GE', meaning: 'General Enquiry'),
  (code: 'DP', meaning: 'Deposit Pending'),
  (code: 'DC', meaning: 'Date in change'),
  (code: 'NA', meaning: 'Not Available'),
  (code: 'NR', meaning: 'No Response'),
  (code: 'LO', meaning: 'Lost to other hotel'),
  (code: 'FP', meaning: 'Future Plan'),
  (code: 'WC', meaning: 'Wrong Contact'),
  (code: 'GR', meaning: 'Group Requirements'),
  (code: 'AP', meaning: 'Approval Pending'),
  (code: 'FU', meaning: 'Follow up required'),
  (code: 'LI', meaning: 'Location Issue'),
  (code: 'RE', meaning: 'Rate Expectations'),
];

/// "NR" -> "NR - No Response"; an old / unknown code as it is; "" for none
String turnAwayLabel(String? code) {
  final c = code?.trim() ?? '';
  if (c.isEmpty) return '';
  for (final t in turnAwayCodes) {
    if (t.code == c) return '${t.code} - ${t.meaning}';
  }
  return c;
}
