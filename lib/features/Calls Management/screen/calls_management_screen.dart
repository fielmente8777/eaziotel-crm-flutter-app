import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_snackbar.dart';
import 'package:eazotel/features/whatsapp/services/whatsapp_chat_opener.dart';
import 'package:eazotel/utils/theme/custome_them/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';

import '../controller/calls_controller.dart';
import '../models/call_model.dart';
import 'call_details_screen.dart';
import 'widgets/call_card.dart';
import 'widgets/calls_filter_bar.dart';
import 'widgets/make_call_dialog.dart';

class CallsManagementScreen extends StatefulWidget {
  const CallsManagementScreen({super.key, this.openCallSid});

  /// Set = opens this call's details over the list (from global search)
  final String? openCallSid;

  @override
  State<CallsManagementScreen> createState() => _CallsManagementScreenState();
}

class _CallsManagementScreenState extends State<CallsManagementScreen> {
  @override
  void initState() {
    super.initState();
    final sid = widget.openCallSid ?? '';
    if (sid.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _openCall(sid));
    }
  }

  Future<void> _openCall(String sid) async {
    final controller = Get.find<CallsController>();
    final call = await controller.findBySid(sid);
    if (!mounted) return;
    if (call == null) {
      AppSnackbar.info('Call not found');
      return;
    }
    _openDetails(context, controller, call);
  }

  void _openDetails(
    BuildContext context,
    CallsController controller,
    CallModel call,
  ) {
    Get.to(
      () => CallDetailsScreen(
        callId: call.id,
        onWhatsapp: (call) => _openWhatsapp(context, controller, call),
        onCall: (call) =>
            showMakeCallDialog(context, number: call.customerNumber),
      ),
    );
  }

  // ============================================================
  // ACTIONS
  // ============================================================

  /// Opens the in-app WhatsApp conversation.
  /// If there is no conversation with this number, opens Add Contact (number pre-filled).
  Future<void> _openWhatsapp(
    BuildContext context,
    CallsController controller,
    CallModel call,
  ) async {
    if (controller.openingWhatsappId.value.isNotEmpty) return;

    controller.openingWhatsappId.value = call.id;

    try {
      await WhatsappChatOpener.open(
        context,
        phone: call.customerNumber,
        hid: controller.hotelId,
        onLoaded: () => controller.openingWhatsappId.value = '',
      );
    } finally {
      controller.openingWhatsappId.value = '';
    }
  }

  /// Value changed from the dropdown. For "Follow Up", also ask for the follow-up date.
  Future<void> _changeField(
    BuildContext context,
    CallsController controller,
    CallModel call,
    CallField field,
    String value,
  ) async {
    DateTime? followUpDate;

    if (field == CallField.stage && value == 'Follow Up') {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);

      followUpDate = await showDatePicker(
        context: context,
        helpText: 'Follow up date',
        initialDate: today.add(const Duration(days: 1)),
        firstDate: today,
        lastDate: today.add(const Duration(days: 365)),
      );

      // No date picked -> do not change the stage
      if (followUpDate == null) return;
    }

    await controller.updateField(
      call,
      field,
      value,
      followUpDate: followUpDate,
    );
  }

  /// "Add name": the name stays with every call of that number
  Future<void> _addName(CallsController controller, CallModel call) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _GuestNameDialog(number: call.customerNumber),
    );
    if (name == null || name.trim().isEmpty) return;
    await controller.saveGuestName(call, name);
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(CallsController());

    return Scaffold(
      appBar: AppBar(title: const Text('Calls Management')),
      body: SafeArea(
        child: Column(
          children: [
            CallsFilterBar(controller: controller),
            Expanded(child: _list(context, controller)),
          ],
        ),
      ),
    );
  }

  Widget _list(BuildContext context, CallsController controller) {
    return Obx(() {
      if (controller.isLoading.value) {
        return const _CallsShimmerList();
      }

      final error = controller.errorMessage.value;
      final calls = controller.calls;

      if (calls.isEmpty) {
        if (error == null && controller.isFiltered) {
          return _Message(
            icon: Icons.search_off_rounded,
            title: 'No calls match',
            actionLabel: 'Clear search and filters',
            onRetry: () async => controller.clearFilters(),
          );
        }
        return _Message(
          icon: error != null ? Icons.error_outline : Icons.call_outlined,
          title: error ?? 'No calls found',
          onRetry: controller.loadCalls,
        );
      }

      final loadingMore = controller.isLoadingMore.value;
      final playingId = controller.playingCallId.value;
      final loadingId = controller.loadingRecordingId.value;
      final whatsappId = controller.openingWhatsappId.value;

      return RefreshIndicator(
        onRefresh: controller.loadCalls,
        child: NotificationListener<ScrollNotification>(
          onNotification: (notification) {
            // Request the next page a little before reaching the bottom
            if (notification.metrics.pixels >=
                notification.metrics.maxScrollExtent - 300) {
              controller.loadMore();
            }
            return false;
          },
          child: ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            itemCount: calls.length + (loadingMore ? 1 : 0),
            itemBuilder: (context, index) {
              if (index >= calls.length) {
                return const _CallShimmerCard();
              }

              final call = calls[index];

              return CallCard(
                index: index,
                call: call,
                isPlaying: playingId == call.id,
                isRecordingLoading: loadingId == call.id,
                isWhatsappLoading: whatsappId == call.id,
                onWhatsapp: () => _openWhatsapp(context, controller, call),
                onCall: () =>
                    showMakeCallDialog(context, number: call.customerNumber),
                onToggleRecording: () => controller.toggleRecording(call),
                onFieldChanged: (field, value) =>
                    _changeField(context, controller, call, field, value),
                onTap: () => _openDetails(context, controller, call),
                staffName: controller.staffName(call.staffNumber),
                onAddName: () => _addName(controller, call),
              );
            },
          ),
        ),
      );
    });
  }
}

// ============================================================
// ADD NAME
// ============================================================

class _GuestNameDialog extends StatefulWidget {
  const _GuestNameDialog({required this.number});

  final String number;

  @override
  State<_GuestNameDialog> createState() => _GuestNameDialogState();
}

class _GuestNameDialogState extends State<_GuestNameDialog> {
  final _field = TextEditingController();

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  void _save() => Navigator.pop(context, _field.text.trim());

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add name'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Every call from ${widget.number} will show this name.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _field,
            autofocus: true,
            maxLength: 80,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(hintText: "Guest's name"),
            onSubmitted: (_) => _save(),
          ),
        ],
      ),
      actions: [
        AppButton(
          label: 'Cancel',
          variant: AppButtonVariant.text,
          onPressed: () => Navigator.pop(context),
        ),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: _field,
          builder: (_, value, _) => AppButton(
            label: 'Save',
            onPressed: value.text.trim().isEmpty ? null : _save,
          ),
        ),
      ],
    );
  }
}

// ============================================================
// EMPTY / ERROR
// ============================================================

class _Message extends StatelessWidget {
  const _Message({
    required this.icon,
    required this.title,
    required this.onRetry,
    this.actionLabel = 'Retry',
  });

  final IconData icon;
  final String title;
  final Future<void> Function() onRetry;
  final String actionLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 52, color: theme.colorScheme.onSurfaceVariant),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 14),
            AppButton(
              label: actionLabel,
              icon: Icons.refresh,
              variant: AppButtonVariant.secondary,
              onPressed: onRetry,
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// SHIMMER (loading)
// ============================================================

class _CallsShimmerList extends StatelessWidget {
  const _CallsShimmerList();

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      itemCount: 5,
      itemBuilder: (_, _) => const _CallShimmerCard(),
    );
  }
}

class _CallShimmerCard extends StatelessWidget {
  const _CallShimmerCard();

  Widget _bar(double width, {double height = 12}) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final border = isDark ? TAppColors.darkBorder : TAppColors.lightBorder;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? TAppColors.darkCard : TAppColors.lightCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Shimmer.fromColors(
        baseColor: border,
        highlightColor: Color.lerp(border, Colors.white, isDark ? 0.12 : 0.7)!,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [_bar(90), const Spacer(), _bar(70)]),
            const SizedBox(height: 16),
            Row(
              children: [
                _bar(110, height: 16),
                const Spacer(),
                _bar(110, height: 16),
              ],
            ),
            const SizedBox(height: 16),
            _bar(200),
            const SizedBox(height: 14),
            Row(
              children: [
                _bar(80, height: 24),
                const SizedBox(width: 8),
                _bar(100, height: 24),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
