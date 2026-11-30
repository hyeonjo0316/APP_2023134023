import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/expense.dart';
import '../widgets/balance_card.dart';
import '../widgets/budget_summary.dart';
import '../widgets/expense_form.dart';
import '../widgets/expense_history.dart';
import '../widgets/today_waste_card.dart';
import '../widgets/waste_trial_dialog.dart';

/// The main dashboard screen showing balance, budget summary,
/// today's waste, the expense entry form, and expense history.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  static const int _totalBudget = 1000000;
  static const int _savingsGoal = 300000;

  final List<Expense> _expenses = [];
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _memoController = TextEditingController();

  ExpenseType? _selectedType;
  int _selectedNavIndex = 0;

  int get _initialSpendableMoney => _totalBudget - _savingsGoal;

  int get _totalSpent =>
      _expenses.fold(0, (total, e) => total + e.amount);

  int get _remainingMoney => _initialSpendableMoney - _totalSpent;

  int get _todayWastedMoney {
    final now = DateTime.now();
    return _expenses
        .where((e) =>
            e.type == ExpenseType.wasted &&
            e.spentAt.year == now.year &&
            e.spentAt.month == now.month &&
            e.spentAt.day == now.day)
        .fold(0, (total, e) => total + e.amount);
  }

  int get _todayWastedCount {
    final now = DateTime.now();
    return _expenses
        .where((e) =>
            e.type == ExpenseType.wasted &&
            e.spentAt.year == now.year &&
            e.spentAt.month == now.month &&
            e.spentAt.day == now.day)
        .length;
  }

  @override
  void dispose() {
    _amountController.dispose();
    _memoController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _saveExpense() async {
    final amount = int.tryParse(
        _amountController.text.replaceAll(',', '').trim());

    if (amount == null || amount <= 0 || _selectedType == null) {
      _showMessage('1원 이상의 올바른 금액과 지출 태그를 선택해 주세요.');
      return;
    }

    var pleaMemo = '';

    if (_selectedType == ExpenseType.wasted) {
      await HapticFeedback.heavyImpact();
      final result = await showDialog<String>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => const WasteTrialDialog(),
      );
      if (!mounted) return;
      if (result == null || result.trim().isEmpty) {
        _showMessage('낭비 지출은 한 줄 변명을 작성해야 저장할 수 있습니다.');
        return;
      }
      pleaMemo = result.trim();
    }

    setState(() {
      _expenses.insert(
        0,
        Expense(
          amount: amount,
          memo: _memoController.text.trim(),
          type: _selectedType!,
          spentAt: DateTime.now(),
          pleaMemo: pleaMemo,
        ),
      );
      _amountController.clear();
      _memoController.clear();
      _selectedType = null;
    });

    _showMessage('지출 내역을 메모리에 추가했습니다.');
  }

  @override
  Widget build(BuildContext context) {
    const primaryPurple = Color(0xFF7B72EF);

    return Scaffold(
      backgroundColor: const Color(0xFFF3F3FF),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF3F3FF),
        elevation: 0,
        leadingWidth: 48,
        leading: const Padding(
          padding: EdgeInsets.only(left: 16),
          child: Icon(Icons.bar_chart_rounded, color: primaryPurple, size: 26),
        ),
        title: const Text(
          '쓸 수 있는 돈',
          style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18),
        ),
        actions: [
          _MonthBadge(),
          const SizedBox(width: 12),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
          children: [
            BalanceCard(
              remainingMoney: _remainingMoney,
              initialSpendableMoney: _initialSpendableMoney,
              totalSpent: _totalSpent,
            ),
            const SizedBox(height: 14),
            BudgetSummary(
              totalBudget: _totalBudget,
              savingsGoal: _savingsGoal,
            ),
            const SizedBox(height: 12),
            TodayWasteCard(
              todayWastedMoney: _todayWastedMoney,
              todayWastedCount: _todayWastedCount,
            ),
            const SizedBox(height: 20),
            ExpenseForm(
              amountController: _amountController,
              memoController: _memoController,
              selectedType: _selectedType,
              onTypeChanged: (type) => setState(() => _selectedType = type),
              onSave: _saveExpense,
            ),
            const SizedBox(height: 20),
            ExpenseHistory(expenses: _expenses),
          ],
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedNavIndex,
        onTap: (i) => setState(() => _selectedNavIndex = i),
        selectedItemColor: primaryPurple,
        unselectedItemColor: const Color(0xFFAFAFCB),
        backgroundColor: Colors.white,
        type: BottomNavigationBarType.fixed,
        selectedLabelStyle: const TextStyle(
            fontWeight: FontWeight.w700, fontSize: 11),
        unselectedLabelStyle: const TextStyle(fontSize: 11),
        items: const [
          BottomNavigationBarItem(
              icon: Icon(Icons.home_rounded), label: '홈'),
          BottomNavigationBarItem(
              icon: Icon(Icons.bar_chart_rounded), label: '통계'),
          BottomNavigationBarItem(
              icon: Icon(Icons.emoji_events_rounded), label: '리워드'),
          BottomNavigationBarItem(
              icon: Icon(Icons.settings_rounded), label: '설정'),
        ],
      ),
    );
  }
}

/// Month selector badge shown in the AppBar.
class _MonthBadge extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final label = '${now.month}월';
    return GestureDetector(
      onTap: () {},
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFE0DEFF)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.calendar_month_rounded,
                size: 14, color: Color(0xFF7B72EF)),
            const SizedBox(width: 4),
            Text(
              '이번달 ($label)',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Color(0xFF7B72EF),
              ),
            ),
            const SizedBox(width: 2),
            const Icon(Icons.keyboard_arrow_down_rounded,
                size: 16, color: Color(0xFF7B72EF)),
          ],
        ),
      ),
    );
  }
}
