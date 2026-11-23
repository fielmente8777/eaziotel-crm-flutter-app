// ============================================================
// ADD LEAD FORM OPTIONS (web: data/constant.js Sources, Stages)
// (label, value): value is what the server saves
// ============================================================

const leadFormSources = <(String, String)>[
  ('Eazbot', 'eazbot'),
  ('Webform', 'webform'),
  ('WhatsApp', 'whatsapp'),
  ('Facebook', 'facebook'),
  ('Google', 'google'),
  ('Visitors', 'visitors'),
  ('Exotel', 'exotel'),
  ('Insta - Ad & DM', 'insta_ad_dm'),
  ('Front desk', 'front_desk'),
  ('Booking Engine', 'booking_engine'),
  ('Email', 'email'),
];

const leadFormStages = <(String, String)>[
  ('Open Queries', 'Open'),
  ('Contacted', 'Contacted'),
  ('Converted', 'Converted'),
  ('Out Of Budget', 'Out Of Budget'),
  ('Potential For Later', 'Potential'),
  ('Quotation Provided', 'Quotation Provided'),
  ('Dead Lead', 'Dead Lead'),
  ('Date Sold Out', 'Date Sold Out'),
  ('Duplicate', 'Duplicate'),
  ('Follow up', 'Follow Up'),
  ('Not Respond', 'Not Respond'),
  ('Qualified', 'Qualified'),
  ('Not Qualified', 'Not Qualified'),
  ('Turn Away', 'Turn Away'),
  ('Closure', 'Closure'),
  ('Hot', 'Hot'),
];

/// A note written while adding a lead
class NewLeadNote {
  const NewLeadNote({
    required this.activitySource,
    required this.message,
    required this.createdAt,
  });

  final String activitySource;
  final String message;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
    'activitySource': activitySource,
    'message': message,
    'createdAt': createdAt.toUtc().toIso8601String(),
  };
}

/// At least 7 digits; +, spaces, dashes and brackets allowed around them
bool isLeadPhone(String text) =>
    RegExp(r'^\+?[\d\s()-]+$').hasMatch(text) &&
    text.replaceAll(RegExp(r'\D'), '').length >= 7;

bool isLeadEmail(String text) =>
    RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(text);
