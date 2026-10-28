// ============================================================
// CONTACTS SCREEN  (web: pages/Contacts/Contacts.jsx)
//
//   top    : search (name / phone / email) + count
//   list   : one card per contact (tap = edit, call, WhatsApp, delete)
//   bottom : "Add contact" button
//
// Phone: one column. Tablet / window: cards in a grid.
// Pull down = refresh. Loading = shimmer (no spinner).
// ============================================================

import 'package:eazotel/features/leads/screen/widgets/leads_style.dart';
import 'package:eazotel/features/marketing/screen/widgets/marketing_common.dart';
import 'package:eazotel/features/setting_screen/screen/widgets/setting_section_card.dart';
import 'package:eazotel/features/whatsapp/screen/widgets/whatsapp_ui.dart';
import 'package:eazotel/features/whatsapp/services/whatsapp_chat_opener.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../controller/contacts_controller.dart';
import '../models/contacts_response_model.dart';
import 'widgets/contact_form.dart';

class ContactsScreen extends StatefulWidget {
  const ContactsScreen({super.key});

  @override
  State<ContactsScreen> createState() => _ContactsScreenState();
}

class _ContactsScreenState extends State<ContactsScreen> {
  // Fresh data every time the screen opens
  final c = Get.put(ContactsController());

  @override
  void dispose() {
    Get.delete<ContactsController>(force: true);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return Scaffold(
      backgroundColor: p.inner,
      appBar: AppBar(
        backgroundColor: p.card,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Obx(() {
          c.contactsResponse.value; // rebuild when the response changes
          final count = c.totalCount;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Contacts',
                style: TextStyle(
                  color: p.text,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (!c.isLoading.value)
                Text(
                  '$count ${count == 1 ? 'contact' : 'contacts'}',
                  style: TextStyle(color: p.subText, fontSize: 12),
                ),
            ],
          );
        }),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(64),
          child: _SearchBar(c: c),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showContactForm(context),
        backgroundColor: p.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: const Text('Add contact'),
      ),
      body: SafeArea(
        top: false,
        child: Obx(() {
          if (c.isLoading.value) {
            return const LeadsShimmer(padding: EdgeInsets.all(16));
          }

          final error = c.errorMessage.value;
          if (error != null) {
            return MarketingState(
              icon: Icons.cloud_off_rounded,
              message: error,
              onRetry: c.load,
            );
          }

          final items = c.visible;
          return RefreshIndicator(
            onRefresh: () => c.load(silent: true),
            child: items.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      MarketingState(
                        icon: Icons.contacts_outlined,
                        message: c.isSearching
                            ? 'No contact matches your search.'
                            : 'No contacts yet. Tap "Add contact" to add one.',
                      ),
                    ],
                  )
                : _ContactsList(
                    c: c,
                    contacts: items,
                    showCount: !c.isSearching,
                  ),
          );
        }),
      ),
    );
  }
}

// ============================================================
// SEARCH
// ============================================================

class _SearchBar extends StatelessWidget {
  const _SearchBar({required this.c});

  final ContactsController c;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Obx(() {
        final hasText = c.search.value.isNotEmpty;
        return TextField(
          controller: c.searchController,
          onChanged: c.setSearch,
          textInputAction: TextInputAction.search,
          style: TextStyle(color: p.text, fontSize: 14),
          decoration: InputDecoration(
            isDense: true,
            hintText: 'Search name, phone or email',
            hintStyle: TextStyle(color: p.subText, fontSize: 14),
            prefixIcon: Icon(Icons.search_rounded, color: p.subText, size: 20),
            suffixIcon: hasText
                ? IconButton(
                    onPressed: c.clearSearch,
                    icon: Icon(Icons.close_rounded, color: p.subText, size: 18),
                  )
                : null,
            filled: true,
            fillColor: p.inner,
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: p.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: p.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: p.primary, width: 1.5),
            ),
          ),
        );
      }),
    );
  }
}

// ============================================================
// LIST / GRID
// ============================================================

/// The server sends every contact in one response. The list is lazy:
/// Flutter builds only the cards on screen (+ a little ahead), so there is
/// no "add 10 more" step that would rebuild the list while scrolling.
class _ContactsList extends StatelessWidget {
  const _ContactsList({
    required this.c,
    required this.contacts,
    required this.showCount,
  });

  final ContactsController c;
  final List<ContactModel> contacts;

  /// "That's all N contacts" at the end (not for search results)
  final bool showCount;

  @override
  Widget build(BuildContext context) {
    const padding = EdgeInsets.fromLTRB(16, 16, 16, 16);
    final footer = _ListFooter(count: showCount ? contacts.length : 0);

    return LayoutBuilder(
      builder: (context, box) {
        if (box.maxWidth < 700) {
          // Every card has the same height: measure one sample card
          // instead of each card while scrolling (smoother scrolling)
          return CustomScrollView(

            physics: const AlwaysScrollableScrollPhysics(),
            // build cards a little before they scroll into view
            cacheExtent: 800,
            slivers: [
              SliverPadding(
                padding: padding,
                sliver: SliverPrototypeExtentList(
                  prototypeItem: _CardGap(
                    child: _ContactCard(c: c, contact: _prototype),
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (_, i) => _CardGap(
                      child: _ContactCard(c: c, contact: contacts[i]),
                    ),
                    childCount: contacts.length,
                  ),
                ),
              ),
              SliverToBoxAdapter(child: footer),
            ],
          );
        }

        return CustomScrollView(

          physics: const AlwaysScrollableScrollPhysics(),
          cacheExtent: 800,
          slivers: [
            SliverPadding(
              padding: padding,
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 460,
                  mainAxisExtent: 188,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                ),
                delegate: SliverChildBuilderDelegate(
                  (_, i) => _ContactCard(c: c, contact: contacts[i]),
                  childCount: contacts.length,
                ),
              ),
            ),
            SliverToBoxAdapter(child: footer),
          ],
        );
      },
    );
  }
}

/// Sample contact used only to measure the card height (never shown)
final ContactModel _prototype = ContactModel(
  id: '_prototype',
  name: 'Name',
  phone: '0000000000',
  email: 'mail@example.com',
  addedFrom: 'webform',
  createdAt: 'Wed, 26 Nov 2025 10:39:13 GMT',
);

/// Card + the 10px gap below it (the gap is part of the fixed height)
class _CardGap extends StatelessWidget {
  const _CardGap({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      Padding(padding: const EdgeInsets.only(bottom: 10), child: child);
}

/// End of the list: "That's all N contacts" (0 = nothing shown)
class _ListFooter extends StatelessWidget {
  const _ListFooter({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    return Padding(
      // room so the last card is not under the "Add contact" button
      padding: const EdgeInsets.only(top: 8, bottom: 80),
      child: Center(
        child: Text(
          count > 10 ? "That's all $count contacts" : '',
          style: TextStyle(color: p.subText, fontSize: 12.5),
        ),
      ),
    );
  }
}

// ============================================================
// CONTACT CARD
// ============================================================

class _ContactCard extends StatelessWidget {
  const _ContactCard({required this.c, required this.contact});

  final ContactsController c;
  final ContactModel contact;

  Future<void> _call() async {
    final uri = Uri(scheme: 'tel', path: contact.phoneText);
    if (!await launchUrl(uri)) {
      Get.snackbar('Call', 'Could not open the phone app.');
    }
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final name = contact.nameText.isEmpty ? 'this contact' : contact.nameText;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete contact'),
        content: Text('Delete $name? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFFDC2626),
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true) c.delete(contact);
  }

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final hasPhone = contact.phoneText.isNotEmpty;

    return Material(
      color: p.card,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => showContactForm(context, contact: contact),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: p.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  WaAvatar(
                    name: contact.nameText.isEmpty ? contact.phoneText : contact.nameText,
                    size: 42,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          contact.nameText.isEmpty ? '—' : contact.nameText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: p.text,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          contact.createdLabel,
                          // one line, so every card has the same height
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: p.subText, fontSize: 11.5),
                        ),
                      ],
                    ),
                  ),
                  _SourceChip(label: contact.sourceText),
                  Obx(() {
                    final deleting = c.deletingId.value == contact.id;
                    return IconButton(
                      onPressed: deleting || c.deletingId.value.isNotEmpty
                          ? null
                          : () => _confirmDelete(context),
                      icon: Icon(
                        deleting
                            ? Icons.hourglass_top_rounded
                            : Icons.delete_outline_rounded,
                        size: 20,
                        color: const Color(0xFFDC2626),
                      ),
                    );
                  }),
                ],
              ),
              const SizedBox(height: 10),
              _InfoRow(
                icon: Icons.phone_outlined,
                text: hasPhone ? contact.phoneText : 'No phone',
                muted: !hasPhone,
                actions: hasPhone
                    ? [
                        _MiniAction(
                          icon: Icons.call_rounded,
                          color: const Color(0xFF0EA5E9),
                          tooltip: 'Call',
                          onTap: _call,
                        ),
                        _MiniAction(
                          icon: Icons.chat_rounded,
                          color: const Color(0xFF16A34A),
                          tooltip: 'WhatsApp chat',
                          onTap: () => WhatsappChatOpener.open(
                            context,
                            phone: contact.phoneText,
                            hid: c.hotelId,
                          ),
                        ),
                      ]
                    : const [],
              ),
              const SizedBox(height: 4),
              _InfoRow(
                icon: Icons.mail_outline_rounded,
                // The API sends "undefined" / "" / nothing for many contacts
                // (WhatsApp contacts never have an email)
                text: contact.emailText.isEmpty
                    ? 'No email'
                    : contact.emailText,
                muted: contact.emailText.isEmpty,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SourceChip extends StatelessWidget {
  const _SourceChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    if (label == '-') return const SizedBox.shrink();
    final p = SettingPalette(context);
    return Container(
      constraints: const BoxConstraints(maxWidth: 110),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: p.primary.withValues(alpha: p.isDark ? .2 : .1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: p.isDark ? const Color(0xFFC7D2FE) : p.primary,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.text,
    this.actions,
    this.muted = false,
  });

  final IconData icon;
  final String text;
  final List<Widget>? actions;

  /// Grey italic text ("No email" / "No phone")
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    return SizedBox(
      height: 34,
      child: Row(
        children: [
          Icon(icon, size: 16, color: p.subText),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: muted ? p.subText : p.text,
                fontSize: 13.5,
                fontStyle: muted ? FontStyle.italic : FontStyle.normal,
              ),
            ),
          ),
          ...?actions,
        ],
      ),
    );
  }
}

class _MiniAction extends StatelessWidget {
  const _MiniAction({
    required this.icon,
    required this.color,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 6, right: 4),
      // Semantics instead of Tooltip: same label for screen readers,
      // much lighter to build in a long list
      child: Semantics(
        button: true,
        label: tooltip,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: color.withValues(alpha: .12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 16, color: color),
          ),
        ),
      ),
    );
  }
}
