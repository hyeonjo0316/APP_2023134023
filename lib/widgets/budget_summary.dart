import 'package:flutter/material.dart';

import '../utils/currency_format.dart';

/// Shows a row of two summary cards for total budget and savings goal.
class BudgetSummary extends StatelessWidget {
  const BudgetSummary({
    super.key,
    required this.totalBudget,
    required this.savingsGoal,
  });

  final int totalBudget;
  final int savingsGoal;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: SummaryCard(
            title: '총 예산',
            amount: won(totalBudget),
            icon: Icons.account_balance_wallet_rounded,
            iconBg: const Color(0xFFEAE8FD),
            iconColor: const Color(0xFF7B72EF),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: SummaryCard(
            title: '저축 목표',
            amount: won(savingsGoal),
            icon: Icons.savings_rounded,
            iconBg: const Color(0xFFE6F5F0),
            iconColor: const Color(0xFF2DB58A),
          ),
        ),
      ],
    );
  }
}

/// A single summary card showing an icon, label, and formatted amount.
class SummaryCard extends StatelessWidget {
  const SummaryCard({
    super.key,
    required this.title,
    required this.amount,
    required this.icon,
    required this.iconBg,
    required this.iconColor,
  });

  final String title;
  final String amount;
  final IconData icon;
  final Color iconBg;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Color(0xFF9B9BB5),
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    amount,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF2D2D4E),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
