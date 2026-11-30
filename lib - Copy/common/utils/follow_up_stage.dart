// Lead stages + the "Follow Up" rounds of a lead / chat / call
// (web data/constant.js: Stages, FOLLOW_UP_STAGES, followUpStageFor, stageLabel).
// A follow up always needs a date (and time): the app never saves the stage
// without one.

/// One stage: what the user sees and what the server saves
typedef LeadStage = ({String label, String value});

/// Same list, labels and values as the web dashboard
const List<LeadStage> leadStages = [
  (label: 'Open Queries', value: 'Open'),
  (label: 'Contacted', value: 'Contacted'),
  (label: 'Converted', value: 'Converted'),
  (label: 'Out Of Budget', value: 'Out Of Budget'),
  (label: 'Potential For Later', value: 'Potential'),
  (label: 'Quotation Provided', value: 'Quotation Provided'),
  (label: 'Dead Lead', value: 'Dead Lead'),
  (label: 'Date Sold Out', value: 'Date Sold Out'),
  (label: 'Duplicate', value: 'Duplicate'),
  // three follow-up rounds; round 1 keeps the old value "Follow Up"
  (label: 'Follow up 1', value: 'Follow Up'),
  (label: 'Follow up 2', value: 'Follow Up 2'),
  (label: 'Follow up 3', value: 'Follow Up 3'),
  (label: 'Not Respond', value: 'Not Respond'),
  (label: 'Qualified', value: 'Qualified'),
  (label: 'Not Qualified', value: 'Not Qualified'),
  (label: 'Turn Away', value: 'Turn Away'),
  (label: 'Closure', value: 'Closure'),
  (label: 'Hot', value: 'Hot'),
];

/// The follow-up rounds, in order. Each needs a follow-up date.
const List<String> followUpStages = ['Follow Up', 'Follow Up 2', 'Follow Up 3'];

String _key(String s) => s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

/// true for any follow-up round in any spelling
/// (Follow Up, follow-up, Follow up 1, Follow Up 2, FollowUp3)
bool isFollowUpStage(String stage) => const {
  'followup',
  'followup1',
  'followup2',
  'followup3',
}.contains(_key(stage));

/// The saved value of a stage given as a label or value in any spelling
/// ("Open Queries" -> "Open", "Follow up 1" -> "Follow Up"); unknown as is.
String stageValue(String stage) {
  final k = _key(stage);
  if (k == 'followup1') return 'Follow Up';
  for (final s in leadStages) {
    if (_key(s.value) == k || _key(s.label) == k) return s.value;
  }
  return stage.trim();
}

/// A stage's name as shown ("Follow Up" -> "Follow up 1"); unknown as is
String stageLabel(String value) {
  final v = stageValue(value);
  for (final s in leadStages) {
    if (s.value == v) return s.label;
  }
  return value;
}

/// The stage a new follow-up date puts a lead in: its own round if it is in
/// one, else round 1
String followUpStageFor(String current) =>
    isFollowUpStage(current) ? stageValue(current) : followUpStages.first;
