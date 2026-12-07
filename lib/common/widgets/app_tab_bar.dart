import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:my_wellness/common/res/colors.dart';

class AppTabBar extends StatelessWidget implements PreferredSizeWidget {
  final TabController controller;
  final List<String> tabs;
  final List<String?> heroTags;
  final bool isScrollable;
  final ValueChanged<int>? onTap;

  const AppTabBar({
    super.key,
    required this.controller,
    required this.tabs,
    this.heroTags = const <String?>[],
    this.isScrollable = false,
    this.onTap,
  });

  @override
  Size get preferredSize => const Size.fromHeight(48);

  @override
  Widget build(BuildContext context) {
    return TabBar(
      controller: controller,
      isScrollable: isScrollable,
      tabAlignment: isScrollable ? TabAlignment.start : null,
      onTap: onTap,
      indicatorColor: AppColors.textOnPrimary,
      indicatorWeight: 2,
      indicatorSize: TabBarIndicatorSize.label,
      labelPadding: const EdgeInsets.symmetric(horizontal: 16),
      labelStyle: GoogleFonts.poppins(
        fontSize: 15,
        fontWeight: FontWeight.w600,
      ),
      unselectedLabelStyle: GoogleFonts.poppins(
        fontSize: 14,
        fontWeight: FontWeight.w500,
      ),
      labelColor: AppColors.background,
      unselectedLabelColor: AppColors.background.withValues(alpha: 0.68),
      dividerColor: Colors.transparent,
      tabs: [
        for (var index = 0; index < tabs.length; index++)
          Tab(
            child: heroTags.length != tabs.length || heroTags[index] == null
                ? Text(tabs[index])
                : Hero(
                    tag: heroTags[index]!,
                    flightShuttleBuilder:
                        (
                          context,
                          animation,
                          direction,
                          fromHeroContext,
                          toHeroContext,
                        ) => (toHeroContext.widget as Hero).child,
                    child: Text(tabs[index]),
                  ),
          ),
      ],
    );
  }
}
