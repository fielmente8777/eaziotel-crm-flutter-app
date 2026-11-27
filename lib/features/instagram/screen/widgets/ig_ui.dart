// ============================================================
// INSTAGRAM UI helpers: colours, avatar, time labels
// ============================================================

import 'package:cached_network_image/cached_network_image.dart';
import 'package:eazotel/features/whatsapp/screen/widgets/whatsapp_ui.dart';
import 'package:eazotel/utils/theme/custome_them/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/instagram_models.dart';

class IgPalette {
  IgPalette(BuildContext context)
    : isDark = Theme.of(context).brightness == Brightness.dark;

  final bool isDark;

  /// Instagram pink (tabs, badges, send)
  static const Color pink = Color(0xFFE1306C);
  static const gradient = LinearGradient(
    begin: Alignment.bottomLeft,
    end: Alignment.topRight,
    colors: [Color(0xFFF58529), Color(0xFFDD2A7B), Color(0xFF8134AF)],
  );

  Color get accent => isDark ? const Color(0xFFF472B6) : pink;
  Color get card => isDark ? TAppColors.darkCard : TAppColors.lightCard;
  Color get border => isDark ? TAppColors.darkBorder : TAppColors.lightBorder;
  Color get text => isDark ? TAppColors.darkText : TAppColors.lightText;
  Color get sub =>
      isDark ? TAppColors.darkSecondaryText : TAppColors.lightSecondaryText;
  Color get chatBg =>
      isDark ? const Color(0xFF0F1115) : const Color(0xFFF7F7F9);

  /// guest bubble
  Color get inBubble =>
      isDark ? const Color(0xFF262A33) : const Color(0xFFEFEFF2);
  Color tint(Color c) => c.withValues(alpha: isDark ? .18 : .12);
}

/// Profile photo, else the first letter (same colours as WhatsApp)
class IgAvatar extends StatelessWidget {
  const IgAvatar({super.key, required this.conversation, this.size = 50});

  final IgConversation conversation;
  final double size;

  @override
  Widget build(BuildContext context) {
    final letter = WaAvatar(name: conversation.displayName, size: size);
    if (conversation.profilePic.isEmpty) return letter;
    return ClipOval(
      child: CachedNetworkImage(
        imageUrl: conversation.profilePic,
        width: size,
        height: size,
        fit: BoxFit.cover,
        placeholder: (_, _) => letter,
        errorWidget: (_, _, _) => letter,
      ),
    );
  }
}

/// List time: 4:30 PM today, "Yesterday", weekday, else 12 Nov
String igListTime(DateTime? t) {
  if (t == null) return '';
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(t.year, t.month, t.day);
  final diff = today.difference(day).inDays;
  if (diff == 0) return DateFormat('h:mm a').format(t);
  if (diff == 1) return 'Yesterday';
  if (diff < 7) return DateFormat('EEEE').format(t);
  return DateFormat('d MMM').format(t);
}

String igDayLabel(DateTime t) {
  final now = DateTime.now();
  final diff = DateTime(
    now.year,
    now.month,
    now.day,
  ).difference(DateTime(t.year, t.month, t.day)).inDays;
  if (diff == 0) return 'Today';
  if (diff == 1) return 'Yesterday';
  return DateFormat('d MMMM yyyy').format(t);
}
