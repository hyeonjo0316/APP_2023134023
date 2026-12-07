import 'package:flutter/material.dart';

import '../models/bank_notification.dart';
import '../models/expense.dart';
import '../utils/formatters.dart';

/// User selection returned from [BankExpenseConfirmDialog].
class BankExpenseConfirmation {
  /// Creates a [BankExpenseConfirmation].
  const BankExpenseConfirmation({required this.memo, required this.type});

  /// Final memo text confirmed or edited by the user.
  final String memo;

  /// Chosen expense classification ([ExpenseType.essential] or
  /// [ExpenseType.wasted]).
  final ExpenseType type;
}

/// Modal dialog prompting the user to classify a parsed bank notification as
/// essential or wasted before adding it to session expenses.
class BankExpenseConfirmDialog extends StatefulWidget {
  /// Creates a [BankExpenseConfirmDialog] for [expense].
  const BankExpenseConfirmDialog({super.key, required this.expense});

  /// Parsed bank withdrawal/payment notification.
  final ParsedBankExpense expense;

  @override
  State<BankExpenseConfirmDialog> createState() =>
      _BankExpenseConfirmDialogState();
}

class _BankExpenseConfirmDialogState extends State<BankExpenseConfirmDialog> {
  late final TextEditingController _memoController = TextEditingController(
    text: widget.expense.memo,
  );

  ExpenseType? _selectedType;
  String? _errorText;

  @override
  void dispose() {
    _memoController.dispose();
    super.dispose();
  }

  void _submit() {
    if (_selectedType == null) {
      setState(() => _errorText = '필수 지출 또는 낭비 지출을 선택해 주세요.');
      return;
    }

    Navigator.of(context).pop(
      BankExpenseConfirmation(
        memo: _memoController.text.trim(),
        type: _selectedType!,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bankLabel = widget.expense.bankName.isEmpty
        ? '은행 알림 감지'
        : '${widget.expense.bankName} 알림 감지';

    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      contentPadding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
      actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFEDEFFE),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.notifications_active_rounded,
                  size: 14,
                  color: Color(0xFF5267D8),
                ),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    bankLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF5267D8),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            '결제 알림을 지출로 등록할까요?',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w900,
              color: Color(0xFF282E42),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF5F6FA),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '인식된 결제 금액',
                    style: TextStyle(fontSize: 11, color: Color(0xFF777D8B)),
                  ),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      formatWon(widget.expense.amount),
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF5267D8),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    widget.expense.rawText,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF858B98),
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _memoController,
              decoration: InputDecoration(
                labelText: '거래 내용 메모',
                filled: true,
                fillColor: const Color(0xFFF7F8FB),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              '지출 태그 선택',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _TagChoiceChip(
                    label: '필수 지출',
                    icon: Icons.check_circle_outline,
                    color: const Color(0xFF27866D),
                    selected: _selectedType == ExpenseType.essential,
                    onTap: () => setState(() {
                      _selectedType = ExpenseType.essential;
                      _errorText = null;
                    }),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _TagChoiceChip(
                    label: '낭비 지출',
                    icon: Icons.gavel,
                    color: const Color(0xFFD64B50),
                    selected: _selectedType == ExpenseType.wasted,
                    onTap: () => setState(() {
                      _selectedType = ExpenseType.wasted;
                      _errorText = null;
                    }),
                  ),
                ),
              ],
            ),
            if (_errorText != null) ...[
              const SizedBox(height: 8),
              Text(
                _errorText!,
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFFD64B50),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('무시'),
        ),
        FilledButton(
          onPressed: _submit,
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFF5267D8),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: const Text(
            '등록하기',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
      ],
    );
  }
}

class _TagChoiceChip extends StatelessWidget {
  const _TagChoiceChip({
    required this.label,
    required this.icon,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.10) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? color : const Color(0xFFE1E4EC),
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 17, color: color),
            const SizedBox(width: 5),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: color,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
