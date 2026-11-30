// ============================================================
// EMAIL HTML HELPERS
//   textToHtml      : a message typed on the phone -> simple email HTML
//   htmlToText      : the plain-text part of an email
//   withPreviewText : the hidden inbox line after the subject (web emailUtils)
// ============================================================

String escapeHtml(String text) => text
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    .replaceAll("'", '&#39;');

final _link = RegExp(r'(https?://[^\s<]+)');

/// Paragraphs on empty lines, line breaks kept, links clickable
String textToHtml(String text) {
  final blocks = text.trim().split(RegExp(r'\n\s*\n'));
  return blocks.where((b) => b.trim().isNotEmpty).map((b) {
    final body = escapeHtml(b.trim())
        .replaceAllMapped(_link, (m) => '<a href="${m[1]}">${m[1]}</a>')
        .replaceAll('\n', '<br>');
    return '<p style="margin:0 0 14px;font-size:15px;line-height:1.6">$body</p>';
  }).join();
}

String htmlToText(String html) => html
    .replaceAll(
      RegExp(r'<(style|script)[^>]*>[\s\S]*?</\1>', caseSensitive: false),
      '',
    )
    .replaceAll(
      RegExp(r'<br\s*/?>|</p>|</div>|</tr>|</h\d>', caseSensitive: false),
      '\n',
    )
    .replaceAll(RegExp(r'<[^>]+>'), '')
    .replaceAll('&nbsp;', ' ')
    .replaceAll('&amp;', '&')
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .replaceAll('&quot;', '"')
    .replaceAll('&#39;', "'")
    .replaceAll(RegExp(r'[ \t]+'), ' ')
    .replaceAll(RegExp(r'\n\s*\n+'), '\n\n')
    .trim();

String withPreviewText(String html, String text) {
  final clean = text.trim();
  if (clean.isEmpty) return html;
  final block =
      '<div data-eaz-preheader style="display:none;font-size:1px;line-height:1px;'
      'max-height:0;max-width:0;opacity:0;overflow:hidden;mso-hide:all;color:transparent">'
      '${escapeHtml(clean)}${'&#847;&zwnj;&nbsp;' * 80}</div>';
  final stripped = html.replaceFirst(
    RegExp(
      r'<div data-eaz-preheader[^>]*>[\s\S]*?</div>',
      caseSensitive: false,
    ),
    '',
  );
  final body = RegExp(r'<body([^>]*)>', caseSensitive: false);
  return body.hasMatch(stripped)
      ? stripped.replaceFirstMapped(body, (m) => '<body${m[1]}>$block')
      : '$block$stripped';
}
