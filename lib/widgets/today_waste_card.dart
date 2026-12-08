import 'package:flutter/material.dart';

import '../utils/formatters.dart';

/// Displays the highlight card summarizing today's wasted spending total.
class TodayWasteCard extends StatelessWidget {
  /// Creates a [TodayWasteCard] showing [todayWastedMoney].
  const TodayWasteCard({super.key, required this.todayWastedMoney, this.onTap});

  /// Sum of wasted expenses recorded today in won.
  final int todayWastedMoney;

  /// Optional callback invoked when the user taps the card.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFFFF4E8),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFFFE2C2)),
          ),
          child: Row(
            children: [
              const CircleAvatar(
                backgroundColor: Color(0xFFFFE2C2),
                child: Icon(Icons.gavel, color: Color(0xFFB86A1B)),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '오늘 낭비한 돈',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      '오늘 기록한 낭비 지출 합계',
                      style: TextStyle(fontSize: 11, color: Colors.black54),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                flex: 0,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 130),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      formatWon(todayWastedMoney),
                      maxLines: 1,
                      style: const TextStyle(
                        color: Color(0xFFB86A1B),
                        fontWeight: FontWeight.w900,
                        fontSize: 17,
                      ),
                    ),
                  ),
                ),
              ),
              if (onTap != null) ...[
                const SizedBox(width: 4),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: Color(0xFFB86A1B),
                  size: 20,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
