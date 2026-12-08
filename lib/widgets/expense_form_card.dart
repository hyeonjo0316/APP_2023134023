import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/expense.dart';

/// Callback signature for submitting raw expense form inputs.
///
/// Returns `true` if the expense was saved and the form should clear.
typedef SaveExpenseCallback = Future<bool> Function({
  required String rawAmount,
  required String memo,
  required ExpenseType? type,
});

/// Form card for entering an expense amount, memo, and classification tag.
class ExpenseFormCard extends StatefulWidget {
  /// Creates an [ExpenseFormCard] that delegates saving to [onSaveExpense].
  const ExpenseFormCard({super.key, required this.onSaveExpense});

  /// Invoked when the user taps the save button.
  final SaveExpenseCallback onSaveExpense;

  @override
  State<ExpenseFormCard> createState() => _ExpenseFormCardState();
}

class _ExpenseFormCardState extends State<ExpenseFormCard> {
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _memoController = TextEditingController();

  ExpenseType? _selectedType;

  @override
  void dispose() {
    _amountController.dispose();
    _memoController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    final saved = await widget.onSaveExpense(
      rawAmount: _amountController.text,
      memo: _memoController.text,
      type: _selectedType,
    );

    if (!mounted || !saved) return;

    setState(() {
      _amountController.clear();
      _memoController.clear();
      _selectedType = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '지출 기록하기',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 5),
          const Text(
            '사용한 금액과 지출 성격을 기록해 보세요.',
            style: TextStyle(fontSize: 12, color: Color(0xFF858B98)),
          ),
          const SizedBox(height: 18),
          TextField(
            controller: _amountController,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(
              labelText: '지출 금액',
              hintText: '예: 10000',
              suffixText: '원',
              prefixIcon: const Icon(Icons.payments_outlined),
              filled: true,
              fillColor: const Color(0xFFF7F8FB),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _memoController,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              labelText: '메모',
              hintText: '예: 점심 식사, 택시 이용',
              prefixIcon: const Icon(Icons.edit_note),
              filled: true,
              fillColor: const Color(0xFFF7F8FB),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            '지출 태그 선택',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _ExpenseTypeButton(
                  title: '필수 지출',
                  subtitle: '꼭 필요한 소비',
                  icon: Icons.check_circle_outline,
                  selectedColor: const Color(0xFF27866D),
                  selected: _selectedType == ExpenseType.essential,
                  onTap: () =>
                      setState(() => _selectedType = ExpenseType.essential),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ExpenseTypeButton(
                  title: '낭비 지출',
                  subtitle: '다시 생각할 소비',
                  icon: Icons.gavel,
                  selectedColor: const Color(0xFFD64B50),
                  selected: _selectedType == ExpenseType.wasted,
                  onTap: () =>
                      setState(() => _selectedType = ExpenseType.wasted),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton.icon(
              onPressed: _handleSubmit,
              icon: const Icon(Icons.add),
              label: const Text(
                '지출 저장',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF5267D8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ExpenseTypeButton extends StatelessWidget {
  const _ExpenseTypeButton({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.selectedColor,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color selectedColor;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 13),
        decoration: BoxDecoration(
          color: selected
              ? selectedColor.withValues(alpha: 0.09)
              : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? selectedColor : const Color(0xFFE7E9EF),
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: selectedColor, size: 22),
            const SizedBox(width: 7),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: selectedColor,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 10,
                      color: Color(0xFF858B98),
                    ),
                  ),
                ],
              ),
            ),
            if (selected) Icon(Icons.check, color: selectedColor, size: 16),
          ],
        ),
      ),
    );
  }
}
