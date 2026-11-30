import 'package:flutter/material.dart';

import '../utils/currency_format.dart';

/// Displays the user's remaining spendable balance with a gradient card.
class BalanceCard extends StatelessWidget {
  const BalanceCard({
    super.key,
    required this.remainingMoney,
    required this.initialSpendableMoney,
    required this.totalSpent,
  });

  final int remainingMoney;
  final int initialSpendableMoney;
  final int totalSpent;

  @override
  Widget build(BuildContext context) {
    final isOverBudget = remainingMoney < 0;
    final progressValue = initialSpendableMoney == 0
        ? 0.0
        : (totalSpent / initialSpendableMoney).clamp(0.0, 1.0);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isOverBudget
              ? const [Color(0xFFB42332), Color(0xFFE05060)]
              : const [Color(0xFF7B72EF), Color(0xFF9F97F7)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: (isOverBudget
                    ? const Color(0xFFB42332)
                    : const Color(0xFF7B72EF))
                .withValues(alpha: 0.30),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          const Text(
            '이번 달 나의 사용 가능 금액',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 10),
          // Amount
          Text(
            won(remainingMoney),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 40,
              fontWeight: FontWeight.w900,
              letterSpacing: -1.5,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            isOverBudget
                ? '예산을 초과했어요! 지출을 확인해 보세요.'
                : '저축 목표를 제외한 실제 소비 가능 금액이에요!',
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
          const SizedBox(height: 18),
          // Progress bar
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              minHeight: 7,
              value: progressValue,
              backgroundColor: Colors.white.withValues(alpha: 0.25),
              valueColor:
                  const AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '사용 ${won(totalSpent)}',
                style: const TextStyle(
                    color: Colors.white70, fontSize: 11),
              ),
              Text(
                '기준 ${won(initialSpendableMoney)}',
                style: const TextStyle(
                    color: Colors.white70, fontSize: 11),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
