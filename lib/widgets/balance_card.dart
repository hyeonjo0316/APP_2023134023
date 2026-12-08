import 'package:flutter/material.dart';

import '../utils/formatters.dart';

/// Displays the remaining spendable balance card and spending progress bar.
class BalanceCard extends StatelessWidget {
  /// Creates a [BalanceCard] showing current budget consumption metrics.
  const BalanceCard({
    super.key,
    required this.remainingMoney,
    required this.totalSpent,
    required this.initialSpendableMoney,
    required this.isOverBudget,
  });

  /// Remaining spendable amount in won.
  final int remainingMoney;

  /// Total amount spent so far in won.
  final int totalSpent;

  /// Initial spendable budget after deducting savings goal.
  final int initialSpendableMoney;

  /// Whether [remainingMoney] is negative.
  final bool isOverBudget;

  @override
  Widget build(BuildContext context) {
    final balanceColor = isOverBudget ? const Color(0xFFDC3545) : Colors.white;
    final progressValue = initialSpendableMoney == 0
        ? 0.0
        : (totalSpent / initialSpendableMoney).clamp(0.0, 1.0);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isOverBudget
              ? const [Color(0xFFB42332), Color(0xFFDC3545)]
              : const [Color(0xFF5267D8), Color(0xFF7889ED)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: (isOverBudget ? Colors.red : const Color(0xFF5267D8))
                .withValues(alpha: 0.20),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.account_balance_wallet_outlined,
                color: Colors.white70,
                size: 20,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '앞으로 쓸 수 있는 남은 돈',
                      maxLines: 1,
                      style: TextStyle(color: Colors.white70, fontSize: 14),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  '이번 달 예산',
                  style: TextStyle(color: Colors.white, fontSize: 11),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              formatWon(remainingMoney),
              maxLines: 1,
              style: TextStyle(
                color: balanceColor,
                fontSize: 34,
                fontWeight: FontWeight.w900,
                letterSpacing: -1.2,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            isOverBudget
                ? '예산을 초과했어요. 지출을 확인해 보세요.'
                : '고정 지출을 제외한 실제 소비 가능 금액이에요.',
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
          const SizedBox(height: 20),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              minHeight: 8,
              value: progressValue,
              backgroundColor: Colors.white.withValues(alpha: 0.22),
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '사용 ${formatWon(totalSpent)}',
                style: const TextStyle(color: Colors.white70, fontSize: 11),
              ),
              Text(
                '기준 ${formatWon(initialSpendableMoney)}',
                style: const TextStyle(color: Colors.white70, fontSize: 11),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
