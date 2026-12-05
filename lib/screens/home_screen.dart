import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/pressable.dart';
import '../widgets/stats_bar.dart';
import 'explore_screen.dart';
import 'onboarding_screen.dart';
import 'path_screen.dart';
import 'practice_screen.dart';
import 'profile_screen.dart';
import 'quests_screen.dart';
import 'shop_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.initialTab = 0});
  final int initialTab;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late int _tab = widget.initialTab;

  static const _tabs = [('🏠', 'Học'), ('🧭', 'Khám phá'), ('🏋️', 'Luyện tập'), ('🎯', 'Nhiệm vụ'), ('🛍️', 'Cửa hàng'), ('👤', 'Hồ sơ')];

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    // First launch: the welcome steps for the parent come first.
    if (!s.onboarded || s.ageId == null) return const OnboardingScreen();
    final toClaim = s.questsToClaim;
    const pages = [PathScreen(), ExploreScreen(), PracticeScreen(), QuestsScreen(), ShopScreen(), ProfileScreen()];
    const questsTab = 3;
    final wide = MediaQuery.sizeOf(context).width >= 900;
    Widget item(int i, {bool side = false}) => _NavItem(
      key: ValueKey('tab_$i'),
      icon: _tabs[i].$1,
      label: _tabs[i].$2,
      selected: _tab == i,
      badge: i == questsTab ? toClaim : 0,
      horizontal: side,
      onTap: () => setState(() => _tab = i),
    );
    final content = Column(
      children: [
        const StatsBar(),
        Expanded(
          child: IndexedStack(index: _tab, children: pages),
        ),
      ],
    );
    if (wide) {
      // Computers and tablets in landscape: menu on the left.
      return Scaffold(
        body: SafeArea(
          child: Row(
            children: [
              Container(
                width: 220,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(right: BorderSide(color: AppColors.grey, width: 2)),
                ),
                padding: const EdgeInsets.fromLTRB(12, 20, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Padding(
                      padding: EdgeInsets.fromLTRB(10, 0, 10, 20),
                      child: Text(
                        '🧠 Bé Thông Minh',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.green),
                      ),
                    ),
                    for (var i = 0; i < _tabs.length; i++) Padding(padding: const EdgeInsets.only(bottom: 6), child: item(i, side: true)),
                  ],
                ),
              ),
              Expanded(child: content),
            ],
          ),
        ),
      );
    }
    return Scaffold(
      body: SafeArea(bottom: false, child: content),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: AppColors.grey, width: 2)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
            child: MaxWidth(
              child: Row(children: [for (var i = 0; i < _tabs.length; i++) Expanded(child: item(i))]),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.badge = 0,
    this.horizontal = false,
  });
  final String icon;
  final bool horizontal;
  final String label;
  final bool selected;
  final int badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    behavior: HitTestBehavior.opaque,
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      margin: const EdgeInsets.symmetric(horizontal: 2),
      padding: horizontal ? const EdgeInsets.symmetric(vertical: 10, horizontal: 12) : const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: selected ? AppColors.blueLight : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: selected ? AppColors.blueBorder : Colors.transparent, width: 2),
      ),
      child: Flex(
        direction: horizontal ? Axis.horizontal : Axis.vertical,
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Text(icon, style: TextStyle(fontSize: horizontal ? 26 : 24)),
              if (badge > 0)
                Positioned(
                  right: -8,
                  top: -4,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    decoration: BoxDecoration(color: AppColors.red, borderRadius: BorderRadius.circular(10)),
                    child: Text(
                      '$badge',
                      style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
            ],
          ),
          if (horizontal) const SizedBox(width: 14),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: horizontal ? 17 : 11,
                fontWeight: FontWeight.w800,
                color: selected ? AppColors.blueDark : AppColors.greyDark,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
