import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() {
  runApp(const SpendableMoneyApp());
}

class SpendableMoneyApp extends StatelessWidget {
  const SpendableMoneyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '쓸 수 있는 돈',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF5267D8),
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF5F6FA),
        fontFamily: 'Roboto',
      ),
      home: const DashboardScreen(),
    );
  }
}

enum ExpenseType { essential, wasted }

class Expense {
  Expense({
    required this.amount,
    required this.memo,
    required this.type,
    required this.spentAt,
    this.pleaMemo = '',
  });

  final int amount;
  final String memo;
  final ExpenseType type;
  final DateTime spentAt;
  final String pleaMemo;
}

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  // 예시 데이터입니다. 실제 저장소에서 불러오는 값이 아닙니다.
  final int _totalBudget = 1000000;
  final int _savingsGoal = 300000;

  // 지출 내역은 앱 실행 중 메모리에만 보관됩니다.
  final List<Expense> _expenses = [];

  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _memoController = TextEditingController();

  ExpenseType? _selectedType;

  int get _initialSpendableMoney => _totalBudget - _savingsGoal;

  int get _totalSpent =>
      _expenses.fold(0, (total, expense) => total + expense.amount);

  int get _remainingMoney => _initialSpendableMoney - _totalSpent;

  int get _todayWastedMoney {
    final now = DateTime.now();
    return _expenses
        .where((expense) =>
            expense.type == ExpenseType.wasted &&
            expense.spentAt.year == now.year &&
            expense.spentAt.month == now.month &&
            expense.spentAt.day == now.day)
        .fold(0, (total, expense) => total + expense.amount);
  }

  @override
  void dispose() {
    _amountController.dispose();
    _memoController.dispose();
    super.dispose();
  }

  String _won(int value) {
    final digits = value.abs().toString();
    final buffer = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) {
        buffer.write(',');
      }
      buffer.write(digits[i]);
    }
    return '${value < 0 ? '-' : ''}${buffer.toString()}원';
  }

  String _timeText(DateTime dateTime) {
    final hour = dateTime.hour.toString().padLeft(2, '0');
    final minute = dateTime.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _saveExpense() async {
    final amount = int.tryParse(_amountController.text.replaceAll(',', '').trim());

    if (amount == null || amount <= 0 || _selectedType == null) {
      _showMessage('1원 이상의 올바른 금액과 지출 태그를 선택해 주세요.');
      return;
    }

    String pleaMemo = '';

    if (_selectedType == ExpenseType.wasted) {
      // 외부 패키지 없이 Flutter 기본 햅틱 기능을 사용합니다.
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
    final isOverBudget = _remainingMoney < 0;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFFF5F6FA),
        title: const Text(
          '쓸 수 있는 돈',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            tooltip: '예시 데이터 안내',
            onPressed: () => showDialog<void>(
              context: context,
              builder: (context) => AlertDialog(
                title: const Text('데이터 안내'),
                content: const Text(
                  '현재 화면은 예시 예산으로 시작합니다. '
                  '지출 내역과 잔액은 앱 실행 중 메모리에만 저장되며, '
                  '앱을 종료하면 초기화됩니다.',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('확인'),
                  ),
                ],
              ),
            ),
            icon: const Icon(Icons.info_outline),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            _buildBalanceCard(isOverBudget),
            const SizedBox(height: 16),
            _buildBudgetSummary(),
            const SizedBox(height: 16),
            _buildTodayWasteCard(),
            const SizedBox(height: 24),
            _buildExpenseForm(),
            const SizedBox(height: 24),
            _buildExpenseHistory(),
          ],
        ),
      ),
    );
  }

  Widget _buildBalanceCard(bool isOverBudget) {
    final balanceColor =
        isOverBudget ? const Color(0xFFDC3545) : Colors.white;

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
                .withOpacity(0.20),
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
              const Icon(Icons.account_balance_wallet_outlined,
                  color: Colors.white70, size: 20),
              const SizedBox(width: 8),
              const Text(
                '앞으로 쓸 수 있는 남은 돈',
                style: TextStyle(color: Colors.white70, fontSize: 14),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.18),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  '예시 데이터',
                  style: TextStyle(color: Colors.white, fontSize: 11),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            _won(_remainingMoney),
            style: TextStyle(
              color: balanceColor,
              fontSize: 34,
              fontWeight: FontWeight.w900,
              letterSpacing: -1.2,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            isOverBudget
                ? '예산을 초과했어요. 지출을 확인해 보세요.'
                : '저축 목표를 제외한 실제 소비 가능 금액이에요.',
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
          const SizedBox(height: 20),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              minHeight: 8,
              value: _initialSpendableMoney == 0
                  ? 0
                  : (_totalSpent / _initialSpendableMoney)
                      .clamp(0.0, 1.0),
              backgroundColor: Colors.white.withOpacity(0.22),
              valueColor:
                  const AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '사용 ${_won(_totalSpent)}',
                style: const TextStyle(color: Colors.white70, fontSize: 11),
              ),
              Text(
                '기준 ${_won(_initialSpendableMoney)}',
                style: const TextStyle(color: Colors.white70, fontSize: 11),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBudgetSummary() {
    return Row(
      children: [
        Expanded(
          child: _summaryCard(
            title: '한 달 총예산',
            amount: _won(_totalBudget),
            icon: Icons.wallet_outlined,
            color: const Color(0xFF5267D8),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _summaryCard(
            title: '모을 돈',
            amount: _won(_savingsGoal),
            icon: Icons.savings_outlined,
            color: const Color(0xFF159B75),
          ),
        ),
      ],
    );
  }

  Widget _summaryCard({
    required String title,
    required String amount,
    required IconData icon,
    required Color color,
  }) {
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
          Text(title,
              style: const TextStyle(color: Color(0xFF777D8B), fontSize: 12)),
          const SizedBox(height: 5),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              amount,
              style: const TextStyle(
                  fontSize: 17, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTodayWasteCard() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF4E8),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFFFE2C2)),
      ),
      child: Row(
        children: [
          const CircleAvatar(
            backgroundColor: Color(0xFFFFE2C2),
            child: Icon(Icons.gavel, color: Color(0xFFB86A1B)),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('오늘 낭비한 돈',
                    style: TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w700)),
                SizedBox(height: 3),
                Text('오늘 기록한 낭비 지출 합계',
                    style: TextStyle(fontSize: 11, color: Colors.black54)),
              ],
            ),
          ),
          Text(
            _won(_todayWastedMoney),
            style: const TextStyle(
              color: Color(0xFFB86A1B),
              fontWeight: FontWeight.w900,
              fontSize: 17,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExpenseForm() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('지출 기록하기',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
          const SizedBox(height: 5),
          const Text('사용한 금액과 지출 성격을 기록해 보세요.',
              style: TextStyle(fontSize: 12, color: Color(0xFF858B98))),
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
          const Text('지출 태그 선택',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _typeButton(
                  type: ExpenseType.essential,
                  title: '필수 지출',
                  subtitle: '꼭 필요한 소비',
                  icon: Icons.check_circle_outline,
                  selectedColor: const Color(0xFF27866D),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _typeButton(
                  type: ExpenseType.wasted,
                  title: '낭비 지출',
                  subtitle: '다시 생각할 소비',
                  icon: Icons.gavel,
                  selectedColor: const Color(0xFFD64B50),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton.icon(
              onPressed: _saveExpense,
              icon: const Icon(Icons.add),
              label: const Text('지출 저장',
                  style: TextStyle(fontWeight: FontWeight.w800)),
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

  Widget _typeButton({
    required ExpenseType type,
    required String title,
    required String subtitle,
    required IconData icon,
    required Color selectedColor,
  }) {
    final selected = _selectedType == type;

    return InkWell(
      onTap: () => setState(() => _selectedType = type),
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 13),
        decoration: BoxDecoration(
          color: selected ? selectedColor.withOpacity(0.09) : Colors.white,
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
                  Text(title,
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: selectedColor)),
                  const SizedBox(height: 3),
                  Text(subtitle,
                      style: const TextStyle(
                          fontSize: 10, color: Color(0xFF858B98))),
                ],
              ),
            ),
            if (selected)
              Icon(Icons.check, color: selectedColor, size: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildExpenseHistory() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text('최근 지출 내역',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
            const Spacer(),
            Text('${_expenses.length}건',
                style: const TextStyle(
                    color: Color(0xFF858B98), fontSize: 12)),
          ],
        ),
        const SizedBox(height: 12),
        if (_expenses.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Column(
              children: [
                Icon(Icons.receipt_long_outlined,
                    size: 32, color: Color(0xFFB5BAC5)),
                SizedBox(height: 9),
                Text('아직 기록한 지출이 없어요.',
                    style: TextStyle(
                        color: Color(0xFF858B98), fontSize: 13)),
              ],
            ),
          )
        else
          ..._expenses.map(_expenseTile),
      ],
    );
  }

  Widget _expenseTile(Expense expense) {
    final isWasted = expense.type == ExpenseType.wasted;
    final color = isWasted
        ? const Color(0xFFD64B50)
        : const Color(0xFF27866D);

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
            backgroundColor: color.withOpacity(0.10),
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
                  expense.memo.isEmpty
                      ? (isWasted ? '낭비 지출' : '필수 지출')
                      : expense.memo,
                  style: const TextStyle(
                      fontWeight: FontWeight.w800, fontSize: 13),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text(
                      isWasted ? '낭비 지출' : '필수 지출',
                      style: TextStyle(
                          color: color,
                          fontSize: 10,
                          fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _timeText(expense.spentAt),
                      style: const TextStyle(
                          color: Color(0xFF9A9EAA), fontSize: 10),
                    ),
                  ],
                ),
                if (isWasted && expense.pleaMemo.isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Text(
                    '변명: ${expense.pleaMemo}',
                    style: const TextStyle(
                        color: Color(0xFF858B98), fontSize: 11),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '-${_won(expense.amount)}',
            style: const TextStyle(
                fontWeight: FontWeight.w900, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class WasteTrialDialog extends StatefulWidget {
  const WasteTrialDialog({super.key});

  @override
  State<WasteTrialDialog> createState() => _WasteTrialDialogState();
}

class _WasteTrialDialogState extends State<WasteTrialDialog> {
  final TextEditingController _pleaController = TextEditingController();

  @override
  void dispose() {
    _pleaController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
      contentPadding: const EdgeInsets.fromLTRB(24, 8, 24, 8),
      actionsPadding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      title: const Column(
        children: [
          Text('⚖️', style: TextStyle(fontSize: 42)),
          SizedBox(height: 8),
          Text(
            '유죄!',
            style: TextStyle(
              color: Color(0xFFD83F49),
              fontSize: 30,
              fontWeight: FontWeight.w900,
            ),
          ),
          SizedBox(height: 5),
          Text(
            '이 지출은 과연 정당했는가?',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            '판사님께 한 줄 변명을 제출해야 지출을 저장할 수 있습니다.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: Color(0xFF858B98)),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _pleaController,
            autofocus: true,
            maxLines: 2,
            decoration: InputDecoration(
              hintText: '예: 오늘 너무 힘들어서 꼭 필요했어요.',
              filled: true,
              fillColor: const Color(0xFFF7F8FB),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ],
      ),
      actions: [
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: () {
              final plea = _pleaController.text.trim();
              if (plea.isEmpty) return;
              Navigator.pop(context, plea);
            },
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFD64B50),
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('변명 제출하고 저장하기'),
          ),
        ),
      ],
    );
  }
}