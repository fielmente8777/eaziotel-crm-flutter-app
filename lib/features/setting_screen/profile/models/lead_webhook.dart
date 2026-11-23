// ============================================================
// LEAD WEBHOOKS (web: pages/Setting/components/LeadWebhooks.jsx)
//
// Every endpoint the backend accepts leads on, filled in for this account.
// No API: built from ndid, hid and the website domain. Kept in step with
// gian routes/leadWebhook.route.ts and nexon /eazotel/addcontacts.
// ============================================================

import 'package:eazotel/core/constants/api_base_url.dart';
import 'package:flutter/material.dart';

class LeadWebhookField {
  const LeadWebhookField(this.label, this.value);

  final String label;
  final String value;
}

class LeadWebhook {
  const LeadWebhook({
    required this.icon,
    required this.title,
    required this.description,
    required this.fields,
    this.note,
  });

  final IconData icon;
  final String title;
  final String description;
  final String? note;

  /// Empty values are left out
  final List<LeadWebhookField> fields;

  static List<LeadWebhook> build({
    required String ndid,
    required String hid,
    required String domain,
  }) {
    final core = BaseUrl.production;
    final node = BaseUrl.production2;
    final webflowQuery = hid.isEmpty ? '' : '?hid=$hid';

    List<LeadWebhookField> only(List<LeadWebhookField> fields) =>
        fields.where((f) => f.value.isNotEmpty).toList();

    return [
      LeadWebhook(
        icon: Icons.language_rounded,
        title: 'Eazotel website form',
        description:
            'Enquiry forms on your Eazotel website send leads here, '
            'identified by the form domain.',
        fields: only([
          LeadWebhookField('Endpoint (POST)', '$core/eazotel/addcontacts'),
          LeadWebhookField('Form domain (Domain)', domain),
          LeadWebhookField('Location id (hId)', hid),
        ]),
      ),
      LeadWebhook(
        icon: Icons.campaign_rounded,
        title: 'Google Ads lead forms',
        description:
            'In Google Ads → Lead form → Webhook integration, paste the URL '
            'and the key.',
        note: 'Leads go to your first location.',
        fields: only([
          LeadWebhookField('Webhook URL', '$node/api/v1/lead-webhook/create'),
          LeadWebhookField('Key', ndid),
        ]),
      ),
      LeadWebhook(
        icon: Icons.integration_instructions_rounded,
        title: 'WordPress (Elementor forms)',
        description:
            'Add a Webhook action to the form. Name the fields "Full Name", '
            '"Email" and "Contact number"; other fields are kept as lead '
            'details.',
        note: 'Leads go to your first location.',
        fields: only([
          LeadWebhookField(
            'Webhook URL',
            '$node/api/v1/lead-webhook/wordpress/$ndid/create',
          ),
        ]),
      ),
      LeadWebhook(
        icon: Icons.webhook_rounded,
        title: 'Webflow forms',
        description:
            'In Webflow → Site settings → Integrations → Webhooks, add a '
            'Form submission webhook.',
        fields: only([
          LeadWebhookField(
            'Webhook URL',
            '$node/api/v1/lead-webhook/webflow/$ndid/create$webflowQuery',
          ),
        ]),
      ),
    ];
  }
}
