// ============================================================
// GLOBAL SEARCH BUTTON (top of Home, next to the bell)
// ============================================================

import 'package:eazotel/common/widgets/app_button.dart';
import 'package:eazotel/utils/theme/custome_them/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../global_search_screen.dart';

class GlobalSearchButton extends StatelessWidget {
  const GlobalSearchButton({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AppIconButton(
      icon: Icons.search_rounded,
      tooltip: 'Search',
      color: isDark ? TAppColors.darkText : TAppColors.lightText,
      onPressed: () => Get.to(() => const GlobalSearchScreen()),
    );
  }
}
