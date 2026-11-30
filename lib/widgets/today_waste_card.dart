import 'package:flutter/material.dart';

import '../utils/currency_format.dart';

/// Displays the total wasted amount recorded today, with a count badge.
class TodayWasteCard extends StatelessWidget {
  const TodayWasteCard({
    super.key,
    required this.todayWastedMoney,
    this.todayWastedCount = 0,
    this.onTap,
  });

  final int todayWastedMoney;
  final int todayWastedCount;

  /// Optional tap handler (e.g., navigate to waste detail screen).
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF5E8),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFFFDFB0)),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: const Color(0xFFFFE5B4),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.local_fire_department_rounded,
                color: Color(0xFFE07B1A),
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '오늘 낭비한 돈',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF2D2D4E),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '오늘 기록한 낭비 ${todayWastedCount}건 합계',
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFFB89060),
                    ),
                  ),
                ],
              ),
            ),
            Text(
              won(todayWastedMoney),
              style: const TextStyle(
                color: Color(0xFFE07B1A),
                fontWeight: FontWeight.w900,
                fontSize: 16,
              ),
            ),
            const SizedBox(width: 6),
            const Icon(
              Icons.chevron_right_rounded,
              color: Color(0xFFCCA870),
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}
