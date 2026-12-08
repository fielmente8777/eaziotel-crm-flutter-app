// ============================================================
// WHERE A CALLER IS KNOWN FROM (web pages/Calls/components/callSources.js,
// gian services/callContacts/callerIdentity.ts). "exotel" = a number found
// nowhere else: someone who rang the Exotel number directly.
// ============================================================

import 'package:flutter/material.dart';

class CallSource {
  const CallSource(this.key, this.label, this.icon, this.color);

  /// Sent to the API as ?source=whatsapp,meta
  final String key;
  final String label;
  final IconData icon;

  /// null = the plain text colour
  final Color? color;

  static const all = [
    CallSource('whatsapp', 'WhatsApp', Icons.chat_rounded, Color(0xFF25D366)),
    CallSource('meta', 'Meta lead', Icons.facebook_rounded, Color(0xFF0866FF)),
    CallSource(
      'instagram',
      'Instagram',
      Icons.camera_alt_outlined,
      Color(0xFFE1306C),
    ),
    CallSource(
      'google',
      'Google Ads',
      Icons.ads_click_rounded,
      Color(0xFF4285F4),
    ),
    CallSource('eazbot', 'Eazbot', Icons.smart_toy_outlined, null),
    CallSource('website', 'Website form', Icons.language_rounded, null),
    CallSource('contact', 'Saved contact', Icons.person_outline_rounded, null),
    // icons already in the 1.1.6 release: a patch can't add new icon glyphs
    // (the icon font is an asset), so only icons used before are picked here
    CallSource('import', 'Imported', Icons.upload_file_rounded, null),
    CallSource(
      'manual',
      'Added by the team',
      Icons.person_add_alt_1_outlined,
      null,
    ),
    CallSource(
      'exotel',
      'Exotel call',
      Icons.phone_in_talk_outlined,
      Color(0xFF16A3D9),
    ),
  ];

  static CallSource of(String key) =>
      all.firstWhere((s) => s.key == key, orElse: () => all.last);
}
