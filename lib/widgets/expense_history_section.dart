import 'package:flutter/material.dart';

import '../models/expense.dart';
import '../utils/formatters.dart';

/// Displays the recent [expenses] list or an empty-state placeholder.
class ExpenseHistorySection extends StatelessWidget {
  /// Creates an [ExpenseHistorySection] for the given [expenses].
  const ExpenseHistorySection({
    super.key,
    required this.expenses,
    this.onOpenWasteCourt,
  });

  /// Recorded expenses to render, ordered newest first.
  final List<Expense> expenses;

  /// Optional callback invoked when the user taps the Waste Court button.
  final VoidCallback? onOpenWasteCourt;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              '최근 지출 내역',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
            ),
            const SizedBox(width: 8),
            Text(
              '${expenses.length}건',
              style: const TextStyle(color: Color(0xFF858B98), fontSize: 12),
            ),
            const Spacer(),
            if (onOpenWasteCourt != null)
              _WasteCourtButton(onTap: onOpenWasteCourt!),
          ],
        ),
        const SizedBox(height: 12),
        if (expenses.isEmpty)
          const _EmptyExpenseHistory()
        else
          for (final expense in expenses) _ExpenseTile(expense: expense),
      ],
    );
  }
}

class _WasteCourtButton extends StatelessWidget {
  const _WasteCourtButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFEDEFFE),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.balance_rounded, size: 15, color: Color(0xFF5267D8)),
              SizedBox(width: 5),
              Text(
                '낭비 재판소',
                style: TextStyle(
                  color: Color(0xFF5267D8),
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
              SizedBox(width: 2),
              Icon(
                Icons.chevron_right_rounded,
                size: 16,
                color: Color(0xFF5267D8),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyExpenseHistory extends StatelessWidget {
  const _EmptyExpenseHistory();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: const Column(
        children: [
          Icon(Icons.receipt_long_outlined, size: 32, color: Color(0xFFB5BAC5)),
          SizedBox(height: 9),
          Text(
            '아직 기록한 지출이 없어요.',
            style: TextStyle(color: Color(0xFF858B98), fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class _ExpenseTile extends StatelessWidget {
  const _ExpenseTile({required this.expense});

  final Expense expense;

  @override
  Widget build(BuildContext context) {
    final isWasted = expense.type == ExpenseType.wasted;
    final color = isWasted ? const Color(0xFFD64B50) : const Color(0xFF27866D);
    final typeLabel = isWasted ? '낭비 지출' : '필수 지출';

    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: color.withValues(alpha: 0.10),
            child: Icon(
              isWasted ? Icons.gavel : Icons.check,
              color: color,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  expense.memo.isEmpty ? typeLabel : expense.memo,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text(
                      typeLabel,
                      style: TextStyle(
                        color: color,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      formatTime(expense.spentAt),
                      style: const TextStyle(
                        color: Color(0xFF9A9EAA),
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
                if (isWasted && expense.pleaMemo.isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Text(
                    '변명: ${expense.pleaMemo}',
                    style: const TextStyle(
                      color: Color(0xFF858B98),
                      fontSize: 11,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '-${formatWon(expense.amount)}',
            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13),
          ),
        ],
      ),
    );
  }
}
