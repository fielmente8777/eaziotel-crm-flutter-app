// ============================================================
// INTEGRATION ITEM  (web: pages/AppIntegration/integrationsData.jsx,
// integrationHealth.js)
// One app on the Integrations page. "Connected" comes from integration/get
// (result.docs); Send from your email from the sender-mailbox API.
// A connected app can carry a problem (its worst health check).
// ============================================================

import 'package:flutter/material.dart';

/// Tabs on top (web CATEGORIES)
enum IntegrationCategory {
  all('All'),
  messaging('Messaging'),
  leadsAds('Leads & ads'),
  analytics('Analytics');

  const IntegrationCategory(this.label);

  final String label;
}

/// connected | warn | error (connected with a problem) | available
enum IntegrationState { connected, warn, error, available }

class IntegrationItem {
  const IntegrationItem({
    required this.apiKey,
    required this.title,
    required this.description,
    required this.category,
    required this.icon,
    required this.color,
    this.connected = false,
    this.problem = '',
    this.problemIsError = false,
  });

  /// Its name in the integration/get docs (like "metaWhatsapp")
  final String apiKey;
  final String title;
  final String description;
  final IntegrationCategory category;
  final IconData icon;
  final Color color;
  final bool connected;

  /// The worst health check of a connected app ('' = all good)
  final String problem;
  final bool problemIsError;

  IntegrationState get state => !connected
      ? IntegrationState.available
      : problem.isEmpty
      ? IntegrationState.connected
      : problemIsError
      ? IntegrationState.error
      : IntegrationState.warn;

  IntegrationItem copyWith({
    bool? connected,
    String? problem,
    bool? problemIsError,
  }) => IntegrationItem(
    apiKey: apiKey,
    title: title,
    description: description,
    category: category,
    icon: icon,
    color: color,
    connected: connected ?? this.connected,
    problem: problem ?? this.problem,
    problemIsError: problemIsError ?? this.problemIsError,
  );

  static const senderMailbox = 'senderMailbox';

  /// Same apps, names and order as the web dashboard
  static const List<IntegrationItem> all = [
    IntegrationItem(
      apiKey: 'metaWhatsapp',
      title: 'WhatsApp Business',
      description:
          'Chat with guests, send templates and run campaigns from the dashboard.',
      category: IntegrationCategory.messaging,
      icon: Icons.chat_rounded,
      color: Color(0xFF25D366),
    ),
    IntegrationItem(
      apiKey: 'gmail',
      title: 'Gmail',
      description: "Read and reply to your hotel's email inside the dashboard.",
      category: IntegrationCategory.messaging,
      icon: Icons.mail_rounded,
      color: Color(0xFFEA4335),
    ),
    IntegrationItem(
      apiKey: senderMailbox,
      title: 'Send from your email',
      description:
          'Campaigns and newsletters go out from your own address and show in your Sent folder.',
      category: IntegrationCategory.messaging,
      icon: Icons.forward_to_inbox_rounded,
      color: Color(0xFF3B82F6),
    ),
    IntegrationItem(
      apiKey: 'exotel',
      title: 'Exotel',
      description:
          'Call guests from the dashboard and record every call on your Exotel number.',
      category: IntegrationCategory.messaging,
      icon: Icons.call_rounded,
      color: Color(0xFF22C55E),
    ),
    IntegrationItem(
      apiKey: 'otpless',
      title: 'OTPless',
      description:
          'Let guests sign in with WhatsApp or phone, without passwords.',
      category: IntegrationCategory.messaging,
      icon: Icons.verified_user_rounded,
      color: Color(0xFF64748B),
    ),
    IntegrationItem(
      apiKey: 'meta',
      title: 'Meta lead ads',
      description:
          'Bring leads from Facebook and Instagram lead forms straight in.',
      category: IntegrationCategory.leadsAds,
      icon: Icons.all_inclusive_rounded,
      color: Color(0xFF0866FF),
    ),
    IntegrationItem(
      apiKey: 'googleAdsInsight',
      title: 'Google Ads',
      description:
          'See spend, clicks and conversions from your Google Ads campaigns.',
      category: IntegrationCategory.leadsAds,
      icon: Icons.ads_click_rounded,
      color: Color(0xFFF9AB00),
    ),
    IntegrationItem(
      apiKey: 'gmb',
      title: 'Google Business Profile',
      description: 'Manage reviews and see how guests find you on Google Maps.',
      category: IntegrationCategory.leadsAds,
      icon: Icons.storefront_rounded,
      color: Color(0xFF4285F4),
    ),
    IntegrationItem(
      apiKey: 'google_analytics',
      title: 'Google Analytics',
      description: 'Track website traffic and where your bookings come from.',
      category: IntegrationCategory.analytics,
      icon: Icons.insights_rounded,
      color: Color(0xFFF57C00),
    ),
    IntegrationItem(
      apiKey: 'WebsiteTracking',
      title: 'Website tracking',
      description: 'See who visits your website and which pages they look at.',
      category: IntegrationCategory.analytics,
      icon: Icons.track_changes_rounded,
      color: Color(0xFF7C3AED),
    ),
  ];

  /// connected = the docs value is true, or {"status": true}
  static bool isOn(dynamic value) {
    if (value is bool) return value;
    if (value is Map) return value['status'] == true;
    return false;
  }
}

/// Status of the Google account (Search Console): `/google/status/<hid>`
class GoogleConnection {
  const GoogleConnection({this.connected = false, this.email = ''});

  final bool connected;
  final String email;

  factory GoogleConnection.fromJson(Map<String, dynamic> json) =>
      GoogleConnection(
        connected: json['connected'] == true,
        email: json['email']?.toString() ?? '',
      );
}
