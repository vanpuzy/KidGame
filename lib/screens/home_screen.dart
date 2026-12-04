import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/pressable.dart';
import '../widgets/stats_bar.dart';
import 'age_screen.dart';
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

  static const _tabs = [
    ('🏠', 'Học'),
    ('🏋️', 'Luyện tập'),
    ('🎯', 'Nhiệm vụ'),
    ('🛍️', 'Cửa hàng'),
    ('👤', 'Hồ sơ'),
  ];

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    // First launch: ask the child's age before anything else.
    if (s.ageId == null) return const AgeScreen();
    final toClaim = s.questsToClaim;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const StatsBar(),
            Expanded(
              child: IndexedStack(
                index: _tab,
                children: const [PathScreen(), PracticeScreen(), QuestsScreen(), ShopScreen(), ProfileScreen()],
              ),
            ),
          ],
        ),
      ),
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
              child: Row(
                children: [
                  for (var i = 0; i < _tabs.length; i++)
                    Expanded(
                      child: _NavItem(
                        icon: _tabs[i].$1,
                        label: _tabs[i].$2,
                        selected: _tab == i,
                        badge: i == 2 ? toClaim : 0,
                        onTap: () => setState(() => _tab = i),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({required this.icon, required this.label, required this.selected, required this.onTap, this.badge = 0});
  final String icon;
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
          padding: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(
            color: selected ? AppColors.blueLight : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? AppColors.blueBorder : Colors.transparent,
              width: 2,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Text(icon, style: const TextStyle(fontSize: 24)),
                  if (badge > 0)
                    Positioned(
                      right: -8,
                      top: -4,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(color: AppColors.red, borderRadius: BorderRadius.circular(10)),
                        child: Text('$badge',
                            style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800)),
                      ),
                    ),
                ],
              ),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: selected ? AppColors.blueDark : AppColors.greyDark,
                ),
              ),
            ],
          ),
        ),
      );
}
