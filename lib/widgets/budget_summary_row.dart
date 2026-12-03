import 'package:flutter/material.dart';

import '../utils/formatters.dart';

/// Displays side-by-side summary cards for total budget and savings goal.
class BudgetSummaryRow extends StatelessWidget {
  /// Creates a [BudgetSummaryRow] for [totalBudget] and [savingsGoal].
  const BudgetSummaryRow({
    super.key,
    required this.totalBudget,
    required this.savingsGoal,
  });

  /// Monthly total budget in won.
  final int totalBudget;

  /// Monthly savings goal in won.
  final int savingsGoal;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _SummaryCard(
            title: '한 달 총예산',
            amount: formatWon(totalBudget),
            icon: Icons.wallet_outlined,
            color: const Color(0xFF5267D8),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _SummaryCard(
            title: '고정 지출',
            amount: formatWon(savingsGoal),
            icon: Icons.savings_outlined,
            color: const Color(0xFF159B75),
          ),
        ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.title,
    required this.amount,
    required this.icon,
    required this.color,
  });

  final String title;
  final String amount;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 21),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(color: Color(0xFF777D8B), fontSize: 12),
          ),
          const SizedBox(height: 5),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              amount,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}
