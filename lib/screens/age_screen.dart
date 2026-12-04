import 'package:flutter/material.dart';

import '../data/ages.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/pressable.dart';

/// "Bé mấy tuổi?": shown on first launch, and from the profile to change.
class AgeScreen extends StatelessWidget {
  const AgeScreen({super.key, this.fromProfile = false});

  /// Opened from the profile: close after choosing.
  final bool fromProfile;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: fromProfile ? AppBar(backgroundColor: Colors.white, elevation: 0, foregroundColor: AppColors.text) : null,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            MaxWidth(
              width: 520,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('👶', textAlign: TextAlign.center, style: TextStyle(fontSize: 64)),
                  const SizedBox(height: 8),
                  const Text('Bé mấy tuổi?',
                      textAlign: TextAlign.center, style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  const Text(
                    'App sẽ mở sẵn các cấp độ hợp với tuổi của bé và chọn câu hỏi vừa sức. '
                    'Bé vẫn chơi được các cấp dưới, và có thể đổi tuổi trong Hồ sơ.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 15, color: AppColors.textLight),
                  ),
                  const SizedBox(height: 20),
                  for (final b in AgeBand.all)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: OptionTile(
                        key: ValueKey('age${b.id}'),
                        state: s.ageId == b.id ? TileState.selected : TileState.idle,
                        onTap: () {
                          s.setAge(b);
                          if (fromProfile) Navigator.of(context).pop();
                        },
                        child: Row(
                          children: [
                            Text(b.icon, style: const TextStyle(fontSize: 40)),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(b.ages, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                                  Text('${b.name} · Cấp ${b.firstLevel}–${b.lastLevel}',
                                      style: const TextStyle(fontSize: 15, color: AppColors.textLight, fontWeight: FontWeight.w600)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
