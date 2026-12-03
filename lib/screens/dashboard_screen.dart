import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../controllers/dashboard_controller.dart';
import '../models/expense.dart';
import '../widgets/balance_card.dart';
import '../widgets/budget_summary_row.dart';
import '../widgets/expense_form_card.dart';
import '../widgets/today_waste_card.dart';
import '../widgets/waste_trial_dialog.dart';
import 'judge_review_screen.dart';
import 'waste_court_screen.dart';

/// Main dashboard screen displaying budget balance, expense form, and history.
class DashboardScreen extends StatefulWidget {
  /// Creates a [DashboardScreen].
  ///
  /// When [controller] is omitted, an internal [DashboardController] is created
  /// and managed for the lifetime of this screen.
  const DashboardScreen({super.key, this.controller});

  /// Optional shared controller provided by a parent navigation shell.
  final DashboardController? controller;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  DashboardController? _ownedController;

  DashboardController get _controller =>
      widget.controller ?? (_ownedController ??= DashboardController());

  @override
  void dispose() {
    _ownedController?.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _showInfoDialog() {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('데이터 안내'),
        content: const Text(
          '현재 화면은 예시 예산으로 시작합니다. '
          '지출 내역과 잔액은 앱 실행 중 메모리에만 저장되며, '
          '앱을 종료하면 초기화됩니다.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('확인'),
          ),
        ],
      ),
    );
  }

  void _openWasteCourt() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => WasteCourtScreen(controller: _controller),
      ),
    );
  }

  Future<bool> _handleSaveExpense({
    required String rawAmount,
    required String memo,
    required ExpenseType? type,
  }) async {
    final amount = _controller.parsePositiveAmount(rawAmount);

    if (amount == null || type == null) {
      _showMessage('1원 이상의 올바른 금액과 지출 태그를 선택해 주세요.');
      return false;
    }

    var pleaMemo = '';

    if (type == ExpenseType.wasted) {
      // 외부 패키지 없이 Flutter 기본 햅틱 기능을 사용합니다.
      await HapticFeedback.heavyImpact();
      if (!mounted) return false;

      final result = await showDialog<String>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => const WasteTrialDialog(),
      );

      if (!mounted) return false;
      if (result == null || result.trim().isEmpty) {
        _showMessage('낭비 지출은 한 줄 변명을 작성해야 저장할 수 있습니다.');
        return false;
      }
      pleaMemo = result.trim();
    }

    _controller.addExpense(
      amount: amount,
      memo: memo,
      type: type,
      pleaMemo: pleaMemo,
    );

    final totalWastedCount = _controller.wastedExpenses.length;
    if (type == ExpenseType.wasted &&
        totalWastedCount > 0 &&
        totalWastedCount % 5 == 0) {
      final reviewBatch = _controller.wastedExpenses
          .take(5)
          .toList()
          .reversed
          .toList();
      final enterCourt = await Navigator.of(context, rootNavigator: true)
          .push<bool>(
            MaterialPageRoute<bool>(
              builder: (_) => JudgeReviewScreen(
                wastedExpenses: reviewBatch,
                totalWastedCount: totalWastedCount,
              ),
            ),
          );
      if (!mounted) return true;
      if (enterCourt == true) {
        _openWasteCourt();
      }
      return true;
    }

    _showMessage('지출 내역을 메모리에 추가했습니다.');
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFFF5F6FA),
        title: const Row(
          children: [
            Icon(Icons.bar_chart_rounded, color: Color(0xFF5267D8)),
            SizedBox(width: 8),
            Text('쓸 수 있는 돈', style: TextStyle(fontWeight: FontWeight.w800)),
          ],
        ),
        actions: [
          IconButton(
            tooltip: '예시 데이터 안내',
            onPressed: _showInfoDialog,
            icon: const Icon(Icons.info_outline),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: controller,
          builder: (context, _) {
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              children: [
                BalanceCard(
                  remainingMoney: controller.remainingMoney,
                  totalSpent: controller.totalSpent,
                  initialSpendableMoney: controller.initialSpendableMoney,
                  isOverBudget: controller.isOverBudget,
                ),
                const SizedBox(height: 16),
                BudgetSummaryRow(
                  totalBudget: controller.totalBudget,
                  savingsGoal: controller.savingsGoal,
                ),
                const SizedBox(height: 16),
                TodayWasteCard(
                  todayWastedMoney: controller.todayWastedMoney,
                  onTap: _openWasteCourt,
                ),
                const SizedBox(height: 24),
                ExpenseFormCard(onSaveExpense: _handleSaveExpense),
              ],
            );
          },
        ),
      ),
    );
  }
}
