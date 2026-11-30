import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:eazotel/features/Calls%20Management/screen/widgets/make_call_dialog.dart';
import 'package:eazotel/features/leads/screen/widgets/leads_style.dart';
import 'package:eazotel/features/whatsapp/controller/WhatsappConversationMesseg.dart';
import 'package:eazotel/features/whatsapp/controller/whatsappController.dart'; // own path
import 'package:eazotel/features/whatsapp/controller/whatsapp_lead_filter_controller.dart';
import 'package:eazotel/features/whatsapp/models/whatsappMessegesLeads.dart';
import 'package:eazotel/features/whatsapp/screen/widgets/whatsapp_lead_filter_widget.dart';
import 'package:eazotel/features/whatsapp/screen/widgets/whatsappHeadeerWidget/whatsapp_profile_screen.dart';
import 'package:eazotel/features/whatsapp/screen/widgets/whatsapp_ui.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Confirm dialog + delete. Both the header and the message list use it.
Future<void> confirmAndDeleteMessages(
  BuildContext context,
  WhatsappController controller,
  List<String> ids,
) async {
  if (ids.isEmpty) return;

  final confirm = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Delete messages?'),
      content: Text(
        ids.length == 1
            ? 'Are you sure you want to delete conversations?'
            : 'Are you sure you want to delete ${ids.length} conversations?',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Delete', style: TextStyle(color: Colors.red)),
        ),
      ],
    ),
  );

  if (confirm != true) return;

  final ok = await controller.deleteMessages(ids);

  if (!ok) {
    Get.snackbar('Error', 'Messages delete nahi ho paye. Dobara try karo.');
  }
}

class WhatsappConversationHeader extends StatelessWidget
    implements PreferredSizeWidget {
  final WhatsappConversationModel chat;
  final WhatsappController whatsappController;

  const WhatsappConversationHeader({
    super.key,
    required this.chat,
    required this.whatsappController,
  });

  /// This chat's message controller (created in the conversation screen).
  WhatsappConversationDetailController? get _detail {
    final tag = 'whatsapp_chat_${chat.id}';
    return Get.isRegistered<WhatsappConversationDetailController>(tag: tag)
        ? Get.find<WhatsappConversationDetailController>(tag: tag)
        : null;
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (whatsappController.isSelectionMode) {
        return _buildSelectionBar(context);
      }
      if (_detail?.isSearching.value == true) {
        return _buildSearchBar(context);
      }
      return _buildNormalBar(context);
    });
  }

  // ------------------------------------------------------------
  // SEARCH BAR (search messages in this chat)
  // ------------------------------------------------------------
  Widget _buildSearchBar(BuildContext context) {
    final detail = _detail;
    return AppBar(
      elevation: 0,
      backgroundColor: _barColor(context),
      foregroundColor: Colors.white,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back),
        onPressed: detail?.closeSearch,
      ),
      titleSpacing: 0,
      title: detail == null ? null : _ChatSearchField(detail: detail),
    );
  }

  // ------------------------------------------------------------
  // SELECTION BAR (close + count + delete)
  // ------------------------------------------------------------
  Widget _buildSelectionBar(BuildContext context) {
    final count = whatsappController.selectedMessageIds.length;
    final deleting = whatsappController.isDeleting.value;

    return AppBar(
      elevation: 0,
      backgroundColor: _barColor(context),
      foregroundColor: Colors.white,
      leading: IconButton(
        icon: const Icon(Icons.close),
        onPressed: deleting ? null : whatsappController.clearSelection,
      ),
      title: Text('$count selected'),
      actions: [
        if (deleting)
          // Deleting: hourglass (no spinner)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Icon(Icons.hourglass_top_rounded, size: 20),
          )
        else
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: count == 0
                ? null
                : () => confirmAndDeleteMessages(
                    context,
                    whatsappController,
                    whatsappController.selectedMessageIds.toList(),
                  ),
          ),
      ],
    );
  }

  // ------------------------------------------------------------
  // NORMAL BAR
  // ------------------------------------------------------------
  Widget _buildNormalBar(BuildContext context) {
    return AppBar(
      elevation: 0,
      backgroundColor: _barColor(context),
      foregroundColor: Colors.white,
      leading: IconButton(
        onPressed: () => Navigator.of(context).pop(),
        icon: const Icon(Icons.arrow_back),
      ),
      titleSpacing: 0,
      title: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _openProfile(context),
        child: Row(
          children: [
            WaAvatar(
              name: chat.name?.isNotEmpty == true ? chat.name! : chat.phone,
              size: 38,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    chat.name?.isNotEmpty == true ? chat.name! : chat.phone,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    chat.phone,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.white.withValues(alpha: 0.80),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        IconButton(
          tooltip: 'Search',
          onPressed: () => _detail?.openSearch(),
          icon: const Icon(Icons.search),
        ),
        IconButton(
          onPressed: () => showMakeCallDialog(context, number: chat.phone),
          icon: const Icon(Icons.call),
        ),
        IconButton(
          onPressed: () {
            showWhatsappFilterSheet(
              context: context,
              conversationId: chat.id, // your model already has an id
              hid: whatsappController.hid,
              ndid: chat.ndid, // see below
              contact: chat.phone,
              name: chat.name, // the name field in the model
              status: chat.status,
              assignedTo: chat.assignedTo,
              turnAwayCode: chat.turnAwayCode,
              followUpDate: chat.followUpDate,
            );
          },
          icon: const Icon(Icons.more_vert),
        ),
      ],
    );
  }

  void _openProfile(BuildContext context) {
    Get.to(
      () => WhatsappProfileScreen(
        chat: chat,
        whatsappController: whatsappController,
      ),
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}

void showWhatsappFilterSheet({
  required BuildContext context,
  required String conversationId,
  required String hid,
  required String ndid,
  required String contact,
  String? name,
  String? status,
  String? assignedTo,
  String? turnAwayCode,
  String? followUpDate,
}) {
  final latest = WhatsappLeadFilterController.latest(conversationId);
  final controller = WhatsappLeadFilterController(
    conversationId: conversationId,
    hid: hid,
    ndid: ndid,
    contact: contact,
    name: name,
    // values saved in this sheet earlier win over the chat's old ones
    status: latest.status ?? status,
    assignee: latest.assignee ?? assignedTo,
    turnAwayCode: latest.turnAwayCode ?? turnAwayCode,
    followUpDate: latest.followUpDate ?? followUpDate,
  );

  final title = name?.trim().isNotEmpty == true ? name!.trim() : contact;

  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    // no floating grab line from the app theme
    showDragHandle: false,
    useSafeArea: true,
    builder: (sheetContext) {
      final p = LeadsPalette(sheetContext);

      // Same as the Lead Details "Update lead" sheet: opens at 62 %,
      // drag up for 92 %, drag down to close. Header stays on top.
      return DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.62,
        minChildSize: 0.35,
        maxChildSize: 0.92,
        snap: true,
        snapSizes: const [0.62],
        builder: (context, scrollController) => Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
          ),
          child: CustomScrollView(
            controller: scrollController,
            slivers: [
              // ==================================================
              // HEADER: who + close (pinned)
              // ==================================================
              SliverPersistentHeader(
                pinned: true,
                delegate: PinnedHeaderDelegate(
                  height: 96,
                  background: p.card,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(18, 14, 10, 6),
                        child: Row(
                          children: [
                            WaAvatar(name: title, size: 42),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Update lead',
                                    style: TextStyle(
                                      color: p.text,
                                      fontSize: 17,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.2,
                                    ),
                                  ),
                                  Text(
                                    title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: p.subText,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            AppIconButton(
                              icon: Icons.close_rounded,
                              tooltip: 'Close',
                              variant: AppIconButtonVariant.tonal,
                              color: p.subText,
                              size: 38,
                              onPressed: () => Navigator.pop(sheetContext),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(72, 0, 18, 0),
                        child: Text(
                          'Changes save as soon as you tap.',
                          style: TextStyle(color: p.subText, fontSize: 12),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Divider(height: 1, color: p.border),
                    ],
                  ),
                ),
              ),

              // ==================================================
              // STAGE / ATTEMPTED BY / TURN AWAY / FOLLOW UP
              // ==================================================
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  18,
                  18,
                  18,
                  16 + MediaQuery.paddingOf(context).bottom,
                ),
                sliver: SliverToBoxAdapter(
                  child: WhatsappLeadFilterWidget(
                    controller: controller,
                    status: status,
                    assignedTo: latest.assignee ?? assignedTo,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

// ============================================================
// IN-CHAT SEARCH FIELD
// ============================================================

class _ChatSearchField extends StatefulWidget {
  final WhatsappConversationDetailController detail;
  const _ChatSearchField({required this.detail});

  @override
  State<_ChatSearchField> createState() => _ChatSearchFieldState();
}

class _ChatSearchFieldState extends State<_ChatSearchField> {
  late final TextEditingController _field = TextEditingController(
    text: widget.detail.searchQuery.value,
  );

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _field,
      autofocus: true,
      style: const TextStyle(color: Colors.white, fontSize: 15),
      cursorColor: Colors.white,
      textInputAction: TextInputAction.search,
      onChanged: (v) =>
          widget.detail.searchQuery.value = v.trim().toLowerCase(),
      decoration: InputDecoration(
        hintText: 'Search messages…',
        hintStyle: TextStyle(color: Colors.white.withValues(alpha: .7)),
        border: InputBorder.none,
        suffixIcon: Obx(() {
          final has = widget.detail.searchQuery.value.isNotEmpty;
          if (!has) return const SizedBox.shrink();
          return IconButton(
            icon: const Icon(Icons.close, color: Colors.white, size: 20),
            onPressed: () {
              _field.clear();
              widget.detail.searchQuery.value = '';
            },
          );
        }),
      ),
    );
  }
}

/// Chat header color: like WhatsApp (light: green, dark: deep slate)
Color _barColor(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? const Color(0xFF1F2C34)
    : WaPalette.greenDark;
