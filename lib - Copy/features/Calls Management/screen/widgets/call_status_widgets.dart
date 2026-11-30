import 'package:eazotel/utils/theme/custome_them/app_colors.dart';
import 'package:flutter/material.dart';

import '../../models/call_model.dart';

Color callToneColor(CallTone tone) {
  switch (tone) {
    case CallTone.success:
      return TAppColors.success;
    case CallTone.warning:
      return TAppColors.warning;
    case CallTone.error:
      return TAppColors.error;
  }
}

/// Small coloured pill ("Call was successful", "Busy", ...)
class CallBadge extends StatelessWidget {
  final String label;
  final Color color;

  const CallBadge(this.label, this.color, {super.key});

  /// Badge for one side's result (staff / guest)
  factory CallBadge.leg(String? leg) =>
      CallBadge(CallModel.legLabel(leg), callToneColor(CallModel.legTone(leg)));

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// Each call rings two phones in turn; showing both results tells
/// which side the call failed on, which a single status can't.
class CallSteps extends StatelessWidget {
  final CallModel call;
  final Color text;
  final Color subText;

  const CallSteps({
    super.key,
    required this.call,
    required this.text,
    required this.subText,
  });

  @override
  Widget build(BuildContext context) {
    final hotelNumber = call.phoneNumber.isNotEmpty
        ? call.phoneNumber
        : call.to;

    return Column(
      children: call.isIncoming
          ? [
              _step(
                1,
                'Guest called your number',
                '${call.from} → $hotelNumber',
                const CallBadge('Connected', TAppColors.success),
              ),
              _step(
                2,
                'Rang the hotel team',
                call.dialWhomNumber,
                CallBadge.leg(call.toLegStatus),
              ),
            ]
          : [
              _step(
                1,
                'Rang your staff',
                call.from,
                CallBadge.leg(call.fromLegStatus),
              ),
              _step(
                2,
                'Rang the guest',
                call.to,
                CallBadge.leg(call.toLegStatus),
              ),
            ],
    );
  }

  Widget _step(int number, String title, String? phone, Widget result) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 22,
            height: 22,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: subText.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Text(
              '$number',
              style: TextStyle(
                color: text,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: text,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (phone != null && phone.isNotEmpty)
                  Text(phone, style: TextStyle(color: subText, fontSize: 12)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Flexible(child: result),
        ],
      ),
    );
  }
}
