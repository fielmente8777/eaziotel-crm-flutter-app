// ============================================================
// MARKETING EMAIL CARD (web: pages/Setting/components/MarketingEmail.jsx)
//
//   view : address + Custom / Hotel email badge, [Change] or [Add address]
//   edit : field, [Cancel] [Save]
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:eazotel/utils/theme/custome_them/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../screen/widgets/setting_section_card.dart';
import '../../controller/profile_setting_controller.dart';

class SettingMarketingEmailCard extends StatelessWidget {
  const SettingMarketingEmailCard({super.key, required this.controller});

  final ProfileSettingController controller;

  @override
  Widget build(BuildContext context) {
    return SettingSectionCard(
      icon: Icons.mail_outline_rounded,
      title: 'Marketing email',
      subtitle:
          "Email campaigns are sent under this address, and guests' replies "
          'come to it.',
      child: AnimatedSize(
        duration: const Duration(milliseconds: 200),
        curve: kEaseOut,
        alignment: Alignment.topCenter,
        child: Obx(
          () => FadeSwitch(
            child: controller.isEditingMarketingEmail.value
                ? _EditView(key: const ValueKey('edit'), controller: controller)
                : _ReadView(
                    key: const ValueKey('read'),
                    controller: controller,
                  ),
          ),
        ),
      ),
    );
  }
}

class _ReadView extends StatelessWidget {
  const _ReadView({super.key, required this.controller});

  final ProfileSettingController controller;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return Obx(() {
      final saved = controller.savedMarketingEmail.value;
      final hotelEmail = controller.profile?.hotelEmail ?? '';
      final shown = saved.isNotEmpty ? saved : hotelEmail;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: p.border),
            ),
            child: Row(
              children: [
                Icon(Icons.mail_outline_rounded, size: 17, color: p.subText),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    shown.isEmpty ? 'No email address yet' : shown,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: shown.isEmpty ? p.subText : p.text,
                      fontSize: 13.5,
                    ),
                  ),
                ),
                if (saved.isNotEmpty)
                  const _Badge(label: 'Custom', color: TAppColors.success)
                else if (hotelEmail.isNotEmpty)
                  _Badge(label: 'Hotel email', color: p.subText),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            saved.isNotEmpty
                ? 'Replies to campaigns arrive here.'
                : 'Not set: campaigns use your hotel email.',
            style: TextStyle(color: p.subText, fontSize: 12),
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: AppButton(
              label: saved.isNotEmpty ? 'Change' : 'Add address',
              icon: Icons.edit_outlined,
              size: AppButtonSize.small,
              variant: AppButtonVariant.secondary,
              onPressed: controller.startEditingMarketingEmail,
            ),
          ),
        ],
      );
    });
  }
}

class _EditView extends StatelessWidget {
  const _EditView({super.key, required this.controller});

  final ProfileSettingController controller;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return Obx(() {
      final saving = controller.isSavingMarketingEmail.value;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: controller.marketingEmailField,
            autofocus: true,
            enabled: !saving,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            autocorrect: false,
            enableSuggestions: false,
            onChanged: (_) => controller.marketingEmailError.value = null,
            onSubmitted: (_) => controller.saveMarketingEmail(),
            decoration: InputDecoration(
              isDense: true,
              hintText: 'offers@yourhotel.com',
              errorText: controller.marketingEmailError.value,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Guests see this address as the sender.',
            style: TextStyle(color: p.subText, fontSize: 12),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: AppButton(
                  label: 'Cancel',
                  size: AppButtonSize.small,
                  variant: AppButtonVariant.secondary,
                  onPressed: saving
                      ? null
                      : controller.cancelEditingMarketingEmail,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: AppButton(
                  label: 'Save',
                  size: AppButtonSize.small,
                  loading: saving,
                  onPressed: controller.saveMarketingEmail,
                ),
              ),
            ],
          ),
        ],
      );
    });
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(left: 8),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
