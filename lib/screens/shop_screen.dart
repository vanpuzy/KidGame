import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/pressable.dart';
import 'quests_screen.dart' show showRewardDialog;

/// Spend gems: refill hearts, streak freezes, new avatars.
class ShopScreen extends StatelessWidget {
  const ShopScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        MaxWidth(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Expanded(child: Text('Cửa hàng', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800))),
                  Text('💎 ${s.gems}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.blue)),
                ],
              ),
              const SizedBox(height: 4),
              const Text('Chơi game để nhận kim cương, rồi đổi lấy quà nhé!',
                  style: TextStyle(fontSize: 16, color: AppColors.textLight)),
              const SizedBox(height: 20),
              _Item(
                icon: '❤️',
                title: 'Hồi đầy tim',
                body: s.hearts >= AppState.maxHearts ? 'Tim đang đầy rồi!' : 'Có lại ${AppState.maxHearts} tim để chơi tiếp ngay.',
                price: AppState.refillCost,
                enabled: s.hearts < AppState.maxHearts && s.gems >= AppState.refillCost,
                onBuy: () => _buy(context, ShopItem.refill, '❤️', 'Tim đã đầy lại!'),
              ),
              const SizedBox(height: 12),
              _Item(
                icon: '🧊',
                title: 'Băng giữ chuỗi',
                body: 'Giữ chuỗi 🔥 khi lỡ nghỉ 1 ngày. Đang có ${s.streakFreezes}/${AppState.maxFreezes}.',
                price: AppState.freezeCost,
                enabled: s.streakFreezes < AppState.maxFreezes && s.gems >= AppState.freezeCost,
                onBuy: () => _buy(context, ShopItem.freeze, '🧊', 'Bé có thêm 1 băng giữ chuỗi!'),
              ),
              const SizedBox(height: 24),
              const Text('Bạn đồng hành', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text('Mỗi bạn ${AppState.avatarCost} 💎. Chạm bạn đã có để chọn làm ảnh đại diện.',
                  style: const TextStyle(fontSize: 15, color: AppColors.textLight)),
              const SizedBox(height: 12),
              GridView.count(
                crossAxisCount: 5,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 0.62,
                children: [for (final a in AppState.avatars) _Avatar(emoji: a)],
              ),
            ],
          ),
        ),
      ],
    );
  }

  static void _buy(BuildContext context, ShopItem item, String icon, String msg) {
    if (AppScope.read(context).buy(item)) showRewardDialog(context, icon, msg);
  }
}

class _Item extends StatelessWidget {
  const _Item({
    required this.icon,
    required this.title,
    required this.body,
    required this.price,
    required this.enabled,
    required this.onBuy,
  });

  final String icon;
  final String title;
  final String body;
  final int price;
  final bool enabled;
  final VoidCallback onBuy;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.grey, width: 2),
        ),
        child: Row(
          children: [
            Text(icon, style: const TextStyle(fontSize: 40)),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                  Text(body, style: const TextStyle(fontSize: 14, color: AppColors.textLight, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              width: 96,
              child: ChunkyButton(
                label: '$price 💎',
                color: enabled ? AppColors.blue : AppColors.grey,
                shadow: enabled ? AppColors.blueDark : AppColors.greyMid,
                textColor: enabled ? Colors.white : AppColors.greyDark,
                onPressed: enabled ? onBuy : null,
              ),
            ),
          ],
        ),
      );
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.emoji});
  final String emoji;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final owned = s.ownedAvatars.contains(emoji);
    final chosen = s.avatar == emoji;
    final affordable = s.gems >= AppState.avatarCost;
    return GestureDetector(
      onTap: () {
        if (owned) {
          s.chooseAvatar(emoji);
        } else if (affordable) {
          if (s.buy(ShopItem.avatar, avatarEmoji: emoji)) showRewardDialog(context, emoji, 'Chào bạn mới!');
        } else {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text('Cần ${AppState.avatarCost} 💎 để đổi bạn này. Chơi thêm nhé!')));
        }
      },
      child: Container(
        decoration: BoxDecoration(
          color: chosen ? AppColors.blueLight : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: chosen ? AppColors.blueBorder : AppColors.grey, width: 2),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Opacity(opacity: owned ? 1 : 0.5, child: Text(emoji, style: const TextStyle(fontSize: 28))),
            Text(
              chosen ? 'Đang dùng' : (owned ? 'Chọn' : '${AppState.avatarCost}💎'),
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: owned ? AppColors.blueDark : AppColors.textLight),
            ),
          ],
        ),
      ),
    );
  }
}
