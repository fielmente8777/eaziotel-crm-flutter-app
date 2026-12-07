// ============================================================
// LEAD ORIGIN: which ad / place a lead came from
//   Meta lead form ad        : the lead has Meta campaign fields
//   Meta Click-to-WhatsApp   : the guest's first WhatsApp message has adSourceId
//                              (gian saves Meta's referral.source_id on it)
//   Google ad                : gclid / gbraid / wbraid / gad_* / utm_source=google
//   Meta link                : fbclid / utm_source facebook, instagram, meta
//   Website                  : any other source page
// The campaign / page details already show in the Source & tracking card,
// so only the chat origin carries its own facts.
// ============================================================

import 'package:eazotel/features/leads/models/lead_info.dart';
import 'package:eazotel/features/leads/models/leads_responce_modle.dart';

enum LeadOriginKind { metaAd, googleAd, website, none }

class LeadOrigin {
  const LeadOrigin(this.kind, this.title, {this.facts = const []});

  final LeadOriginKind kind;
  final String title;
  final List<LeadFact> facts;

  static const none = LeadOrigin(LeadOriginKind.none, '');

  bool get found => kind != LeadOriginKind.none;

  static const _googleKeys = {
    'gclid',
    'gbraid',
    'wbraid',
    'gad_source',
    'gad_campaignid',
  };
  static const _metaSources = {'facebook', 'fb', 'instagram', 'ig', 'meta'};

  /// From the lead itself (no network)
  static LeadOrigin fromLead(LeadModel lead) {
    if (LeadInfo.campaign(lead).isNotEmpty) {
      return const LeadOrigin(LeadOriginKind.metaAd, 'Meta ad (lead form)');
    }

    final uri = Uri.tryParse(LeadInfo.sourceUrl(lead));
    if (uri == null || !uri.hasScheme) return none;
    final q = uri.queryParameters;
    final utm = (q['utm_source'] ?? '').trim().toLowerCase();

    if (q.keys.any(_googleKeys.contains) || utm.contains('google')) {
      return const LeadOrigin(LeadOriginKind.googleAd, 'Google ad');
    }
    if (q.containsKey('fbclid') ||
        _metaSources.contains(utm) ||
        utm.contains('facebook') ||
        utm.contains('instagram')) {
      return const LeadOrigin(
        LeadOriginKind.metaAd,
        'Meta ad (Facebook / Instagram)',
      );
    }
    return const LeadOrigin(LeadOriginKind.website, 'Website');
  }

  /// A WhatsApp chat that started from a Meta Click-to-WhatsApp ad.
  /// [messages] = the chat's raw message JSON, any order.
  static LeadOrigin fromChat(List<Map<String, dynamic>> messages) {
    Map<String, dynamic>? first;
    DateTime? firstAt;
    for (final m in messages) {
      if ('${m['direction']}' != 'inbound') continue;
      if (LeadInfo.clean(m['adSourceId']).isEmpty) continue;
      final at = LeadInfo.parseDate(m['createdAt']);
      if (first == null ||
          (at != null && firstAt != null && at.isBefore(firstAt))) {
        first = m;
        firstAt = at;
      }
    }
    if (first == null) return none;
    return LeadOrigin(
      LeadOriginKind.metaAd,
      'Meta ad (Click-to-WhatsApp)',
      facts: [
        (label: 'Ad ID', value: LeadInfo.clean(first['adSourceId'])),
        if (firstAt != null)
          (label: 'First message', value: LeadInfo.dateTime(firstAt)),
      ],
    );
  }
}
