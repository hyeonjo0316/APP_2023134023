import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/expense.dart';

/// The expense entry form with amount field, memo field, type selector,
/// and a save button.
class ExpenseForm extends StatelessWidget {
  const ExpenseForm({
    super.key,
    required this.amountController,
    required this.memoController,
    required this.selectedType,
    required this.onTypeChanged,
    required this.onSave,
  });

  final TextEditingController amountController;
  final TextEditingController memoController;
  final ExpenseType? selectedType;

  /// Called when the user taps a type button.
  final ValueChanged<ExpenseType> onTypeChanged;

  /// Called when the user taps the save button.
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '지출 기록하기',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900,
                color: Color(0xFF2D2D4E)),
          ),
          const SizedBox(height: 4),
          const Text(
            '사용한 금액과 지출 성격을 기록해 도세요.',
            style: TextStyle(fontSize: 12, color: Color(0xFF9B9BB5)),
          ),
          const SizedBox(height: 16),
          // 금액 입력
          _InputField(
            controller: amountController,
            hint: '지출 금액',
            icon: Icons.payments_outlined,
            suffix: '원',
            keyboardType: TextInputType.number,
            formatters: [FilteringTextInputFormatter.digitsOnly],
          ),
          const SizedBox(height: 10),
          // 메모 입력
          _InputField(
            controller: memoController,
            hint: '메모 입력하기',
            icon: Icons.edit_note_rounded,
            textInputAction: TextInputAction.done,
          ),
          const SizedBox(height: 16),
          const Text(
            '지출 태그 선택',
            style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: Color(0xFF2D2D4E)),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _TypeButton(
                  type: ExpenseType.essential,
                  title: '필수 지출',
                  subtitle: '꼭 필요한 소비',
                  icon: Icons.check_circle_rounded,
                  selectedColor: const Color(0xFF7B72EF),
                  selectedBg: const Color(0xFFEAE8FD),
                  isSelected: selectedType == ExpenseType.essential,
                  onTap: () => onTypeChanged(ExpenseType.essential),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _TypeButton(
                  type: ExpenseType.wasted,
                  title: '낭비 지출',
                  subtitle: '다시 생각할 소비',
                  icon: Icons.gavel_rounded,
                  selectedColor: const Color(0xFFE05060),
                  selectedBg: const Color(0xFFFDE8EA),
                  isSelected: selectedType == ExpenseType.wasted,
                  onTap: () => onTypeChanged(ExpenseType.wasted),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton.icon(
              onPressed: onSave,
              icon: const Icon(Icons.add_rounded, size: 20),
              label: const Text(
                '지출 저장',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF7B72EF),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Reusable styled input field.
class _InputField extends StatelessWidget {
  const _InputField({
    required this.controller,
    required this.hint,
    required this.icon,
    this.suffix,
    this.keyboardType,
    this.formatters,
    this.textInputAction,
  });

  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final String? suffix;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? formatters;
  final TextInputAction? textInputAction;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      inputFormatters: formatters,
      textInputAction: textInputAction,
      style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: Color(0xFF2D2D4E)),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Color(0xFFBBBBD5), fontSize: 14),
        suffixText: suffix,
        suffixStyle: const TextStyle(
            color: Color(0xFF7B72EF), fontWeight: FontWeight.w700),
        prefixIcon: Icon(icon, color: const Color(0xFF9B9BB5), size: 20),
        filled: true,
        fillColor: const Color(0xFFF5F4FF),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      ),
    );
  }
}

/// Toggle button for selecting an [ExpenseType].
class _TypeButton extends StatelessWidget {
  const _TypeButton({
    required this.type,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.selectedColor,
    required this.selectedBg,
    required this.isSelected,
    required this.onTap,
  });

  final ExpenseType type;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color selectedColor;
  final Color selectedBg;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? selectedBg : const Color(0xFFF5F4FF),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? selectedColor : const Color(0xFFE0DEFF),
            width: isSelected ? 1.8 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(icon,
                color: isSelected ? selectedColor : const Color(0xFFBBBBD5),
                size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: isSelected
                          ? selectedColor
                          : const Color(0xFF9B9BB5),
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                        fontSize: 10, color: Color(0xFFBBBBD5)),
                  ),
                ],
              ),
            ),
            if (isSelected)
              Icon(Icons.check_circle_rounded,
                  color: selectedColor, size: 16),
          ],
        ),
      ),
    );
  }
}
