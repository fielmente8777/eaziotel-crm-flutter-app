import 'package:eazotel/utils/theme/custome_them/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../controller/guest_requests_controller.dart';
import '../models/guest_request_model.dart';
import 'widgets/fo_common.dart';

/// Guest requests raised from the GRM site (web: Grm/AllRequest).
/// Status tabs, search, refreshes every minute.
class GuestRequestsScreen extends StatelessWidget {
  const GuestRequestsScreen({super.key});

  static Color statusColor(String status) {
    switch (status) {
      case 'Pending':
        return TAppColors.warning;
      case 'In Progress':
        return TAppColors.info;
      case 'Completed':
        return TAppColors.success;
      case 'Cancelled':
        return TAppColors.error;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(GuestRequestsController());
    final colors = FoColors.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Guest Requests'),
        actions: [
          Obx(
            () => controller.isRefreshing.value
                ? const Padding(
                    padding: EdgeInsets.all(16),
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : IconButton(
                    tooltip: 'Refresh',
                    icon: const Icon(Icons.refresh_rounded),
                    onPressed: controller.load,
                  ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: TextField(
                onChanged: (value) => controller.search.value = value,
                decoration: InputDecoration(
                  hintText: 'Search name, phone or room',
                  prefixIcon: const Icon(Icons.search),
                  isDense: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            SizedBox(
              height: 44,
              child: Obx(
                () => ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    for (final status in ['', ...guestRequestStatuses])
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(
                            '${status.isEmpty ? 'All' : status} (${controller.countOf(status)})',
                          ),
                          selected: controller.status.value == status,
                          onSelected: (_) => controller.status.value = status,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: Obx(() {
                if (controller.isLoading.value) {
                  return const Center(child: CircularProgressIndicator());
                }

                final error = controller.errorMessage.value;
                final requests = controller.visible;

                if (error != null || requests.isEmpty) {
                  return RefreshIndicator(
                    onRefresh: controller.load,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        const SizedBox(height: 60),
                        FoMessage(
                          icon: error != null
                              ? Icons.cloud_off_outlined
                              : Icons.room_service_outlined,
                          title:
                              error ??
                              (controller.requests.isEmpty
                                  ? 'No guest requests yet.'
                                  : 'No request matches this filter.'),
                          subtitle: controller.requests.isEmpty && error == null
                              ? 'Guests raise requests from the guest request page (see Request settings).'
                              : null,
                          onRetry: controller.load,
                        ),
                      ],
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: controller.load,
                  child: ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    itemCount: requests.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, index) =>
                        _RequestCard(request: requests[index], colors: colors),
                  ),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }
}

class _RequestCard extends StatelessWidget {
  final GuestRequest request;
  final FoColors colors;

  const _RequestCard({required this.request, required this.colors});

  @override
  Widget build(BuildContext context) {
    final r = request;

    return FoBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  r.guestName.isEmpty ? 'Guest' : r.guestName,
                  style: TextStyle(
                    color: colors.text,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              FoBadge(
                r.status.isEmpty ? '-' : r.status,
                GuestRequestsScreen.statusColor(r.status),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Icon(
                Icons.meeting_room_outlined,
                size: 15,
                color: colors.subText,
              ),
              const SizedBox(width: 4),
              Text(
                r.roomNumber.isEmpty ? 'Room -' : 'Room ${r.roomNumber}',
                style: TextStyle(color: colors.text, fontSize: 13),
              ),
              const Spacer(),
              if (r.createdAt != null)
                Text(
                  foDateTime.format(r.createdAt!),
                  style: TextStyle(color: colors.subText, fontSize: 11.5),
                ),
            ],
          ),
          if (r.items.isNotEmpty) ...[
            const SizedBox(height: 10),
            for (final item in r.items)
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text(
                  '• ${item.item}  × ${item.quantity}',
                  style: TextStyle(color: colors.text, fontSize: 13),
                ),
              ),
          ],
          if (r.specialRequest.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              r.specialRequest,
              style: TextStyle(
                color: colors.subText,
                fontSize: 13,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
          if (r.phone.isNotEmpty) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                style: TextButton.styleFrom(padding: EdgeInsets.zero),
                onPressed: () => launchUrl(
                  Uri.parse(
                    'tel:+${r.phone.replaceAll(RegExp(r'[^0-9]'), '')}',
                  ),
                ),
                icon: const Icon(Icons.call_outlined, size: 18),
                label: Text(r.phone),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
