// ============================================================
// INTEGRATION CARDS
//
//   IntegrationCard    : one integration (icon, name, meaning, Connect / Disconnect)
//   SearchConsoleCard  : Google Search Console status
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/common/widgets/app_motion.dart';
import 'package:eazotel/utils/theme/custome_them/app_colors.dart';
import 'package:flutter/material.dart';

import '../../../screen/widgets/setting_section_card.dart';
import '../../models/gsc_settings.dart';
import '../../models/integration_item.dart';

class IntegrationCard extends StatelessWidget {
  const IntegrationCard({
    super.key,
    required this.item,
    required this.onTap,
    this.busy = false,
  });

  final IntegrationItem item;
  final VoidCallback onTap;

  /// Google login is opening -> "Opening..."
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final state = item.state;
    final problemColor = state == IntegrationState.error
        ? TAppColors.error
        : TAppColors.warning;

    return PressScale(
      child: GestureDetector(
        onTap: onTap,
        child: _Box(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Logo(icon: item.icon, color: item.color),
                  const Spacer(),
                  StatusPill(state: state),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                item.title,
                style: TextStyle(
                  color: p.text,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                item.category.label.toUpperCase(),
                style: TextStyle(
                  color: p.subText.withValues(alpha: .8),
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: .6,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                item.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: p.subText,
                  fontSize: 12.5,
                  height: 1.45,
                ),
              ),
              if (item.problem.isNotEmpty) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: problemColor.withValues(alpha: .1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        size: 15,
                        color: problemColor,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          item.problem,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: problemColor,
                            fontSize: 12,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Divider(height: 1, color: p.border),
              const SizedBox(height: 10),
              Row(
                children: [
                  Text(
                    item.connected ? 'Manage' : 'Details',
                    style: TextStyle(
                      color: p.subText,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, size: 16, color: p.subText),
                  const Spacer(),
                  AppButton(
                    label: item.connected
                        ? (item.problem.isNotEmpty ? 'Fix it' : 'Open')
                        : 'Connect',
                    icon: item.connected ? null : Icons.power_rounded,
                    size: AppButtonSize.small,
                    variant: item.connected
                        ? AppButtonVariant.secondary
                        : AppButtonVariant.primary,
                    loading: busy,
                    onPressed: onTap,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Connected / Needs attention / Not working / Available
class StatusPill extends StatelessWidget {
  const StatusPill({super.key, required this.state});

  final IntegrationState state;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final (label, color) = switch (state) {
      IntegrationState.connected => ('Connected', TAppColors.success),
      IntegrationState.warn => ('Needs attention', TAppColors.warning),
      IntegrationState.error => ('Not working', TAppColors.error),
      IntegrationState.available => ('Not connected', p.subText),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class SearchConsoleCard extends StatelessWidget {
  const SearchConsoleCard({
    super.key,
    required this.settings,
    required this.gaConnected,
    required this.onEdit,
  });

  final GscSettings settings;

  /// Search Console cannot be set if GA is not connected
  final bool gaConnected;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);
    final connected = settings.configured;

    final subtitle = !gaConnected
        ? 'Connect Google Analytics first'
        : connected
        ? settings.rawDomain
        : 'Add your website domain';

    return _Box(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _Logo(
                icon: connected ? Icons.check_circle_outline : Icons.search,
                color: connected ? TAppColors.success : p.subText,
              ),
              const Spacer(),
              StatusPill(
                state: connected
                    ? IntegrationState.connected
                    : IntegrationState.available,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Search Console',
            style: TextStyle(
              color: p.text,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: p.subText, fontSize: 12, height: 1.4),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: connected
                ? AppOutlinedButton.icon(
                    onPressed: onEdit,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 40),
                      foregroundColor: p.text,
                      side: BorderSide(color: p.border),
                    ),
                    icon: const Icon(Icons.edit_outlined, size: 16),
                    label: const Text('Edit Settings'),
                  )
                : AppElevatedButton(
                    onPressed: onEdit,
                    style: settingSmallButton(),
                    child: const Text('Set Up'),
                  ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// SMALL PARTS
// ============================================================

class _Box extends StatelessWidget {
  const _Box({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = SettingPalette(context);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: p.softCard,
      child: child,
    );
  }
}

class _Logo extends StatelessWidget {
  const _Logo({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, color: color, size: 22),
    );
  }
}
