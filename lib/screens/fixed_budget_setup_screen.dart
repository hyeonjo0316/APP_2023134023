import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/expense.dart';
import '../utils/formatters.dart';
import 'main_navigation_screen.dart';

/// Initial setup screen where the user enters monthly fixed income and
/// fixed expenses before starting or updating the main budget dashboard.
class FixedBudgetSetupScreen extends StatefulWidget {
  /// Creates a [FixedBudgetSetupScreen].
  ///
  /// When [isInitialSetup] is `true`, submitting navigates directly to
  /// [MainNavigationScreen] with the entered values. When `false`, submitting
  /// returns the entered values via [Navigator.pop] (or invokes [onSubmitted]).
  const FixedBudgetSetupScreen({
    super.key,
    this.initialFixedIncome,
    this.initialFixedExpense,
    this.initialResetDay = 1,
    this.initialExpenses = const [],
    this.isInitialSetup = true,
    this.onInitialSetupCompleted,
    this.onSubmitted,
  });

  /// Optional pre-filled fixed income amount in won.
  final int? initialFixedIncome;

  /// Optional pre-filled fixed expense amount in won.
  final int? initialFixedExpense;

  /// Optional pre-filled monthly reset day (`1..31`).
  final int initialResetDay;

  /// Previously stored expenses forwarded to [MainNavigationScreen].
  final List<Expense> initialExpenses;

  /// Whether this screen is shown as the app launch entry page.
  final bool isInitialSetup;

  /// Optional async handler called before navigating to [MainNavigationScreen]
  /// when initial setup completes.
  final Future<void> Function(int fixedIncome, int fixedExpense, int resetDay)?
  onInitialSetupCompleted;

  /// Optional callback invoked with the validated fixed income and expense.
  final void Function(int fixedIncome, int fixedExpense)? onSubmitted;

  @override
  State<FixedBudgetSetupScreen> createState() => _FixedBudgetSetupScreenState();
}

class _FixedBudgetSetupScreenState extends State<FixedBudgetSetupScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _incomeController;
  late final TextEditingController _expenseController;
  late int _resetDay;

  @override
  void initState() {
    super.initState();
    _incomeController = TextEditingController(
      text: widget.initialFixedIncome?.toString() ?? '',
    );
    _expenseController = TextEditingController(
      text: widget.initialFixedExpense?.toString() ?? '',
    );
    _resetDay = widget.initialResetDay.clamp(1, 31);
  }

  @override
  void dispose() {
    _incomeController.dispose();
    _expenseController.dispose();
    super.dispose();
  }

  int? _parseAmount(String value) {
    final normalized = value.replaceAll(',', '').trim();
    if (normalized.isEmpty) return null;
    return int.tryParse(normalized);
  }

  String? _validateFixedIncome(String? value) {
    final raw = value ?? '';
    if (raw.trim().isEmpty) {
      return '고정 수입을 입력해 주세요.';
    }
    final amount = _parseAmount(raw);
    if (amount == null || amount <= 0) {
      return '고정 수입은 1원 이상으로 입력해 주세요.';
    }
    return null;
  }

  String? _validateFixedExpense(String? value) {
    final raw = value ?? '';
    if (raw.trim().isEmpty) {
      return '고정 지출을 입력해 주세요. (없다면 0 입력)';
    }
    final amount = _parseAmount(raw);
    if (amount == null || amount < 0) {
      return '고정 지출은 0원 이상으로 입력해 주세요.';
    }
    final income = _parseAmount(_incomeController.text);
    if (income != null && amount > income) {
      return '고정 지출은 고정 수입을 초과할 수 없습니다.';
    }
    return null;
  }

  Future<void> _handleSubmit() async {
    FocusScope.of(context).unfocus();
    final isValid = _formKey.currentState?.validate() ?? false;
    if (!isValid) return;

    final fixedIncome = _parseAmount(_incomeController.text)!;
    final fixedExpense = _parseAmount(_expenseController.text)!;

    if (widget.onSubmitted != null) {
      widget.onSubmitted!(fixedIncome, fixedExpense);
      return;
    }

    if (widget.isInitialSetup) {
      final onCompleted = widget.onInitialSetupCompleted;
      if (onCompleted != null) {
        await onCompleted(fixedIncome, fixedExpense, _resetDay);
        if (!mounted) return;
        return;
      }

      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => MainNavigationScreen(
            initialFixedIncome: fixedIncome,
            initialFixedExpense: fixedExpense,
            initialResetDay: _resetDay,
            initialExpenses: widget.initialExpenses,
          ),
        ),
      );
      return;
    }

    Navigator.of(context).pop((
      fixedIncome: fixedIncome,
      fixedExpense: fixedExpense,
      resetDay: _resetDay,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final parsedIncome = _parseAmount(_incomeController.text);
    final parsedExpense = _parseAmount(_expenseController.text);
    final previewSpendable = (parsedIncome != null && parsedExpense != null)
        ? parsedIncome - parsedExpense
        : null;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFFF5F6FA),
        title: Row(
          children: [
            const Icon(
              Icons.account_balance_wallet_rounded,
              color: Color(0xFF5267D8),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                widget.isInitialSetup ? '쓸 수 있는 돈' : '고정 수입 · 고정 지출 수정',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _SetupHeroBanner(isInitialSetup: widget.isInitialSetup),
                    const SizedBox(height: 20),
                    _AmountInputCard(
                      label: '고정 수입',
                      helperText: '월급, 용돈 등 매달 고정으로 들어오는 금액',
                      hintText: '예: 2500000',
                      icon: Icons.south_west_rounded,
                      accentColor: const Color(0xFF5267D8),
                      controller: _incomeController,
                      textInputAction: TextInputAction.next,
                      validator: _validateFixedIncome,
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: 14),
                    _AmountInputCard(
                      label: '고정 지출',
                      helperText: '월세, 통신비, 저축 등 매달 고정으로 나가는 금액',
                      hintText: '예: 800000',
                      icon: Icons.north_east_rounded,
                      accentColor: const Color(0xFF159B75),
                      controller: _expenseController,
                      textInputAction: TextInputAction.done,
                      validator: _validateFixedExpense,
                      onChanged: (_) => setState(() {}),
                      onFieldSubmitted: (_) => _handleSubmit(),
                    ),
                    const SizedBox(height: 14),
                    _ResetDayCard(
                      resetDay: _resetDay,
                      onChanged: (value) {
                        if (value == null) return;
                        setState(() => _resetDay = value);
                      },
                    ),
                    const SizedBox(height: 18),
                    _SpendablePreviewCard(
                      income: parsedIncome,
                      expense: parsedExpense,
                      spendableMoney: previewSpendable,
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      height: 54,
                      child: FilledButton(
                        onPressed: _handleSubmit,
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF5267D8),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: Text(
                          widget.isInitialSetup ? '시작하기' : '저장하기',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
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
      ),
    );
  }
}

class _SetupHeroBanner extends StatelessWidget {
  const _SetupHeroBanner({required this.isInitialSetup});

  final bool isInitialSetup;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF5267D8), Color(0xFF7889ED)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF5267D8).withValues(alpha: 0.20),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              isInitialSetup ? '시작 설정' : '예산 변경',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            '이번 달 고정 수입과\n고정 지출을 알려주세요.',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              height: 1.35,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            '고정 수입에서 고정 지출을 빼고\n실제로 쓸 수 있는 돈을 계산해 드릴게요.',
            style: TextStyle(color: Colors.white70, fontSize: 13, height: 1.45),
          ),
        ],
      ),
    );
  }
}

class _AmountInputCard extends StatelessWidget {
  const _AmountInputCard({
    required this.label,
    required this.helperText,
    required this.hintText,
    required this.icon,
    required this.accentColor,
    required this.controller,
    required this.textInputAction,
    required this.validator,
    required this.onChanged,
    this.onFieldSubmitted,
  });

  final String label;
  final String helperText;
  final String hintText;
  final IconData icon;
  final Color accentColor;
  final TextEditingController controller;
  final TextInputAction textInputAction;
  final String? Function(String?) validator;
  final ValueChanged<String> onChanged;
  final ValueChanged<String>? onFieldSubmitted;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: accentColor.withValues(alpha: 0.12),
                child: Icon(icon, color: accentColor, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF282E42),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      helperText,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF7D8394),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: controller,
            keyboardType: TextInputType.number,
            textInputAction: textInputAction,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            validator: validator,
            onChanged: onChanged,
            onFieldSubmitted: onFieldSubmitted,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: Color(0xFF282E42),
            ),
            decoration: InputDecoration(
              hintText: hintText,
              hintStyle: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: Color(0xFFB0B6C5),
              ),
              suffixText: '원',
              suffixStyle: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: Color(0xFF5A6174),
              ),
              filled: true,
              fillColor: const Color(0xFFF5F6FA),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: accentColor, width: 1.6),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: Color(0xFFD64B50)),
              ),
              focusedErrorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(
                  color: Color(0xFFD64B50),
                  width: 1.6,
                ),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 14,
              ),
              errorMaxLines: 2,
            ),
          ),
        ],
      ),
    );
  }
}

class _SpendablePreviewCard extends StatelessWidget {
  const _SpendablePreviewCard({
    required this.income,
    required this.expense,
    required this.spendableMoney,
  });

  final int? income;
  final int? expense;
  final int? spendableMoney;

  @override
  Widget build(BuildContext context) {
    final isNegative = spendableMoney != null && spendableMoney! < 0;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE5E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '예상 쓸 수 있는 돈',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Color(0xFF777D8B),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            spendableMoney == null
                ? '금액을 입력하면 자동 계산돼요'
                : formatWon(spendableMoney!),
            style: TextStyle(
              fontSize: spendableMoney == null ? 16 : 26,
              fontWeight: FontWeight.w900,
              color: spendableMoney == null
                  ? const Color(0xFF9BA1B0)
                  : (isNegative
                        ? const Color(0xFFD64B50)
                        : const Color(0xFF5267D8)),
            ),
          ),
          if (income != null || expense != null) ...[
            const SizedBox(height: 10),
            Text(
              '고정 수입 ${income == null ? '-' : formatWon(income!)}'
              '  ·  고정 지출 ${expense == null ? '-' : formatWon(expense!)}',
              style: const TextStyle(fontSize: 12, color: Color(0xFF7D8394)),
            ),
          ],
        ],
      ),
    );
  }
}

class _ResetDayCard extends StatelessWidget {
  const _ResetDayCard({required this.resetDay, required this.onChanged});

  final int resetDay;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: const Color(0xFF5267D8)
                    .withValues(alpha: 0.12),
                child: const Icon(
                  Icons.event_repeat_rounded,
                  color: Color(0xFF5267D8),
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '매월 자동 초기화일',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF282E42),
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      '매달 지정한 날짜에 쓸 수 있는 돈과 지출 내역을 초기화해요',
                      style: TextStyle(fontSize: 12, color: Color(0xFF7D8394)),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<int>(
            initialValue: resetDay,
            isExpanded: true,
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.calendar_month_outlined),
              filled: true,
              fillColor: const Color(0xFFF5F6FA),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 14,
              ),
            ),
            items: List.generate(
              31,
              (index) => DropdownMenuItem<int>(
                value: index + 1,
                child: Text(
                  '매월 ${index + 1}일',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF282E42),
                  ),
                ),
              ),
            ),
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
