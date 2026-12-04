/// Joins what the phone's speech recogniser sends into one growing text
/// (notes "Speak to type").
///
/// Seen on a real phone (Android, 2 Dec 2026 logs): partial results grow
/// ("aaj" -> "aaj ka" -> "aaj ka client"); after a short pause it sends
/// EMPTY partials ("") and then starts a new part from zero ("my name is"),
/// usually without ever marking the old part final. Only the last part
/// arrives with final = true.
class SpeechJoin {
  /// [start] = text already in the box; spoken words go after it
  SpeechJoin(String start) : _kept = _withSpace(start.trimRight());

  /// Typed text + finished spoken parts
  String _kept;

  /// Words of the part being spoken now
  String _part = '';

  /// Raw words of the last part marked final (some phones send it again in
  /// front of the next part)
  String _lastFinal = '';

  /// The full text to show
  String get text => '$_kept$_part'.trimRight();

  /// Feed one result; returns the text to show
  String add(String recognised, {required bool isFinal}) {
    final raw = recognised.trim();

    var words = raw;
    if (_lastFinal.isNotEmpty &&
        raw.toLowerCase().startsWith(_lastFinal.toLowerCase())) {
      words = raw.substring(_lastFinal.length).trim();
    }

    // Empty result = the old part ended: keep it, wait for new words
    if (words.isEmpty) {
      _keepPart();
      return text;
    }

    // New part started without an empty result / final in between
    if (_isNewPart(_part, words)) _keepPart();

    _part = words;
    if (isFinal) {
      _keepPart();
      _lastFinal = raw;
    }
    return text;
  }

  void _keepPart() {
    if (_part.isEmpty) return;
    _kept = '$_kept$_part ';
    _part = '';
  }

  /// The words start over: clearly fewer of them, or not more and a different
  /// first word. (A normal correction keeps the start and the length.)
  static bool _isNewPart(String old, String now) {
    if (old.isEmpty || now.isEmpty) return false;
    final o = old.toLowerCase().split(RegExp(r'\s+'));
    final n = now.toLowerCase().split(RegExp(r'\s+'));
    return n.length < o.length - 1 ||
        (n.length <= o.length && n.first != o.first);
  }

  static String _withSpace(String s) => s.isEmpty ? '' : '$s ';
}
