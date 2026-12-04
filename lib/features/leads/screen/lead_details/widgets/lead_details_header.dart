// ============================================================
// LEAD ACTIONS MENU (⋮ on the Lead Details header)
//   Attempted by / Stage / Turn away code / Follow up + Delete lead
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:eazotel/common/widgets/app_snackbar.dart';
import 'package:eazotel/features/leads/controller/lead_details_filter_controller.dart';
import 'package:eazotel/features/leads/models/leads_responce_modle.dart';
import 'package:eazotel/features/leads/screen/lead_details/widgets/lead_detail_dropdown_filter.dart';
import 'package:eazotel/features/leads/screen/widgets/leads_style.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

// ============================================================
// MORE MENU
// ============================================================

void showLeadActionsMenu(BuildContext context, LeadModel leads) {
  final name = leads.name?.trim().isNotEmpty == true
      ? leads.name!.trim()
      : 'Unknown';

  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    // no floating grab line from the app theme
    showDragHandle: false,
    useSafeArea: true,
    builder: (bottomSheetContext) {
      final p = LeadsPalette(bottomSheetContext);

      // Opens at 62 % of the screen; drag up for 92 %, drag down to close.
      // The header stays on top while the chips scroll under it.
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
                            Container(
                              width: 42,
                              height: 42,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: LeadsStyle.avatar(name),
                                borderRadius: BorderRadius.circular(13),
                              ),
                              child: Text(
                                name.characters.first.toUpperCase(),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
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
                                    name,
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
                              onPressed: () =>
                                  Navigator.pop(bottomSheetContext),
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
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      LeadDetailsFilterWidget(leads: leads),

                      const SizedBox(height: 26),

                      // ==========================================
                      // DANGER ZONE
                      // ==========================================
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(
                            0xFFEF4444,
                          ).withValues(alpha: p.isDark ? 0.10 : 0.05),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: const Color(
                              0xFFEF4444,
                            ).withValues(alpha: 0.25),
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Delete this lead',
                                    style: TextStyle(
                                      color: p.text,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    'This cannot be undone.',
                                    style: TextStyle(
                                      color: p.subText,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            AppButton(
                              label: 'Delete',
                              icon: Icons.delete_outline_rounded,
                              variant: AppButtonVariant.danger,
                              size: AppButtonSize.small,
                              onPressed: () {
                                // Close bottom sheet
                                Navigator.pop(bottomSheetContext);

                                // Open confirmation
                                _confirmDeleteLead(context, leads);
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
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
// DELETE CONFIRMATION
// ============================================================

/// Asks, deletes, then closes the page ([context] = the Lead Details page)
void confirmDeleteLead(BuildContext context, LeadModel lead) =>
    _confirmDeleteLead(context, lead);

void _confirmDeleteLead(BuildContext context, LeadModel leads) {
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) {
      return AlertDialog(
        title: const Text('Delete Lead?'),
        content: const Text(
          'Are you sure you want to delete this lead? '
          'This action cannot be undone.',
        ),
        actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
        actions: [
          Row(
            children: [
              Expanded(
                child: AppButton(
                  label: 'Cancel',
                  variant: AppButtonVariant.secondary,
                  onPressed: () => Navigator.pop(dialogContext),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: AppButton(
                  label: 'Delete',
                  icon: Icons.delete_outline_rounded,
                  variant: AppButtonVariant.danger,
                  onPressed: () async {
                    // Close dialog first
                    Navigator.pop(dialogContext);

                    await _deleteLead(context, leads);
                  },
                ),
              ),
            ],
          ),
        ],
      );
    },
  );
}

// ============================================================
// DELETE LEAD
// ============================================================

Future<void> _deleteLead(BuildContext context, LeadModel leads) async {
  // ----------------------------------------------------------
  // Get controller safely
  // ----------------------------------------------------------

  final LeadFilterController controller =
      Get.isRegistered<LeadFilterController>()
      ? Get.find<LeadFilterController>()
      : Get.put(LeadFilterController());

  // Set current lead
  controller.setCurrentLead(leads);

  // ----------------------------------------------------------
  // API DELETE
  // ----------------------------------------------------------

  final bool success = await controller.deleteLead(leads);

  // ----------------------------------------------------------
  // SUCCESS
  // ----------------------------------------------------------

  if (success) {
    // Go back from Lead Details screen; the message shows over the list
    if (context.mounted) {
      Navigator.pop(context);
    }

    AppSnackbar.success(
      'Lead deleted',
      message: '${leads.name ?? 'The lead'} was removed',
    );

    return;
  }

  // ----------------------------------------------------------
  // ERROR
  // ----------------------------------------------------------

  AppSnackbar.error(
    'Could not delete the lead',
    message: 'Please check your internet and try again.',
  );
}
