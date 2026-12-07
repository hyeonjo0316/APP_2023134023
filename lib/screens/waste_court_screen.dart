import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../controllers/dashboard_controller.dart';
import '../models/expense.dart';
import '../utils/formatters.dart';

/// Displays all wasted expenses as "WANTED" trial cards for self-reflection.
class WasteCourtScreen extends StatelessWidget {
  /// Creates a [WasteCourtScreen] reading wasted expenses from [controller].
  const WasteCourtScreen({super.key, required this.controller});

  /// Shared controller providing wasted expense records and mutation methods.
  final DashboardController controller;

  Future<void> _showGuideDialog(BuildContext context) {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('낭비 지출 재판소 안내'),
        content: const Text(
          '낭비로 태그한 지출은 이곳에 수배 전단지로 기록됩니다.\n'
          '내가 남긴 한 줄 변명을 돌아보며 다음 소비를 점검해 보세요.',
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

  Future<void> _openCreateWantedDialog(BuildContext context) async {
    final created = await showDialog<_NewWantedExpense>(
      context: context,
      builder: (dialogContext) => const _CreateWantedDialog(),
    );

    if (created == null) return;

    await HapticFeedback.heavyImpact();
    controller.addExpense(
      amount: created.amount,
      memo: created.memo,
      type: ExpenseType.wasted,
      pleaMemo: created.pleaMemo,
    );

    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('새 낭비 수배 전단지를 등록했습니다.')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFFF5F6FA),
        titleSpacing: 0,
        leading: IconButton(
          tooltip: '뒤로 가기',
          onPressed: () => Navigator.maybePop(context),
          icon: const Icon(Icons.chevron_left_rounded, size: 28),
        ),
        title: const Row(
          children: [
            Icon(Icons.balance_rounded, color: Color(0xFF5267D8), size: 22),
            SizedBox(width: 6),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  '낭비 지출 재판소',
                  maxLines: 1,
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
                ),
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton.icon(
              onPressed: () => _showGuideDialog(context),
              icon: const Icon(Icons.info_outline, size: 16),
              label: const Text('이용 안내', style: TextStyle(fontSize: 12)),
              style: TextButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: const Color(0xFF4F566B),
                padding: const EdgeInsets.symmetric(horizontal: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: controller,
          builder: (context, _) {
            final wastedExpenses = controller.wastedExpenses;

            return Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                    children: [
                      _SummaryBanner(
                        totalWastedMoney: controller.totalWastedMoney,
                      ),
                      const SizedBox(height: 16),
                      if (wastedExpenses.isEmpty)
                        const _EmptyCourtCard()
                      else
                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: wastedExpenses.length,
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                mainAxisSpacing: 12,
                                crossAxisSpacing: 12,
                                childAspectRatio: 0.72,
                              ),
                          itemBuilder: (context, index) => _WantedExpenseCard(
                            expense: wastedExpenses[index],
                          ),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                  child: SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: FilledButton(
                      onPressed: () => _openCreateWantedDialog(context),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF6470E4),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.gavel_rounded, size: 20),
                          SizedBox(width: 8),
                          Text(
                            '수배 전단지 작성하기',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          SizedBox(width: 4),
                          Icon(Icons.chevron_right_rounded, size: 20),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SummaryBanner extends StatelessWidget {
  const _SummaryBanner({required this.totalWastedMoney});

  final int totalWastedMoney;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFFEDEFFE),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: Colors.white.withValues(alpha: 0.75),
            child: const Icon(
              Icons.gavel_rounded,
              color: Color(0xFF5267D8),
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  TextSpan(
                    text: '이번 달 낭비 지출 총 ',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF282E42),
                    ),
                    children: [
                      TextSpan(
                        text: formatWon(totalWastedMoney),
                        style: const TextStyle(color: Color(0xFF5267D8)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 3),
                const Text(
                  '이제, 당신의 소비를 다시 생각해볼 시간이에요!',
                  style: TextStyle(fontSize: 11, color: Color(0xFF6B7285)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyCourtCard extends StatelessWidget {
  const _EmptyCourtCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 36),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Column(
        children: [
          Icon(Icons.verified_outlined, size: 42, color: Color(0xFF5267D8)),
          SizedBox(height: 12),
          Text(
            '아직 기소된 낭비 지출이 없어요!',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
          SizedBox(height: 6),
          Text(
            '낭비 지출을 기록하면 이곳에 수배 전단지로 정리됩니다.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: Color(0xFF858B98)),
          ),
        ],
      ),
    );
  }
}

class _WantedExpenseCard extends StatelessWidget {
  const _WantedExpenseCard({required this.expense});

  final Expense expense;

  @override
  Widget build(BuildContext context) {
    final title = expense.memo.isEmpty ? '낭비 지출' : expense.memo;
    final quote = expense.pleaMemo.isEmpty
        ? '"한 줄 변명 없음"'
        : '"${expense.pleaMemo}"';

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE4E7F4)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF5267D8).withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFF7B84E8),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Text(
              '★ WANTED ★',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.8,
              ),
            ),
          ),
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.center,
                    children: [
                      Container(
                        width: 68,
                        height: 68,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF3F4FC),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: const Icon(
                          Icons.receipt_long_rounded,
                          size: 34,
                          color: Color(0xFF5267D8),
                        ),
                      ),
                      Positioned(
                        right: -12,
                        bottom: -2,
                        child: Transform.rotate(
                          angle: -0.22,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.92),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: const Color(0xFFD64B50),
                                width: 1.8,
                              ),
                            ),
                            child: const Text(
                              '유죄!',
                              style: TextStyle(
                                color: Color(0xFFD64B50),
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Text(
            '$title ${formatWon(expense.amount)}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: Color(0xFF282E42),
            ),
          ),
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0xFFF3F4FA),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              quote,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11, color: Color(0xFF6B7285)),
            ),
          ),
        ],
      ),
    );
  }
}

class _NewWantedExpense {
  const _NewWantedExpense({
    required this.amount,
    required this.memo,
    required this.pleaMemo,
  });

  final int amount;
  final String memo;
  final String pleaMemo;
}

class _CreateWantedDialog extends StatefulWidget {
  const _CreateWantedDialog();

  @override
  State<_CreateWantedDialog> createState() => _CreateWantedDialogState();
}

class _CreateWantedDialogState extends State<_CreateWantedDialog> {
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _memoController = TextEditingController();
  final TextEditingController _pleaController = TextEditingController();
  String? _errorText;

  @override
  void dispose() {
    _amountController.dispose();
    _memoController.dispose();
    _pleaController.dispose();
    super.dispose();
  }

  void _submit() {
    final amount = int.tryParse(
      _amountController.text.replaceAll(',', '').trim(),
    );
    final plea = _pleaController.text.trim();

    if (amount == null || amount <= 0) {
      setState(() => _errorText = '1원 이상의 금액을 입력해 주세요.');
      return;
    }
    if (plea.isEmpty) {
      setState(() => _errorText = '한 줄 변명을 입력해 주세요.');
      return;
    }

    Navigator.pop(
      context,
      _NewWantedExpense(
        amount: amount,
        memo: _memoController.text.trim(),
        pleaMemo: plea,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text(
        '수배 전단지 작성',
        style: TextStyle(fontWeight: FontWeight.w800),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _amountController,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: '낭비 금액',
                hintText: '예: 6000',
                suffixText: '원',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _memoController,
              decoration: const InputDecoration(
                labelText: '지출 내용',
                hintText: '예: 버블티, 야식 배달',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _pleaController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: '판사님께 한 줄 변명',
                hintText: '예: 그걸 꼭 마셔야 했나요?',
              ),
            ),
            if (_errorText != null) ...[
              const SizedBox(height: 10),
              Text(
                _errorText!,
                style: const TextStyle(color: Color(0xFFD64B50), fontSize: 12),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('취소'),
        ),
        FilledButton(
          onPressed: _submit,
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFFD64B50),
          ),
          child: const Text('유죄 판결 등록'),
        ),
      ],
    );
  }
}
