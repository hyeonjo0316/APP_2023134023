import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class BudgetSetupScreen extends StatefulWidget {
  const BudgetSetupScreen({super.key});

  @override
  State<BudgetSetupScreen> createState() => _BudgetSetupScreenState();
}

class _BudgetSetupScreenState extends State<BudgetSetupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _totalBudgetController = TextEditingController();
  final _savingsGoalController = TextEditingController();

  int _resetDay = 25;
  bool _isCompleted = false;

  int? _availableMoney;

  @override
  void dispose() {
    _totalBudgetController.dispose();
    _savingsGoalController.dispose();
    super.dispose();
  }

  int? _parseAmount(String value) {
    // 숫자 입력만 허용하지만, 빈칸이나 매우 큰 값은 별도로 확인합니다.
    return int.tryParse(value.trim());
  }

  String? _validateTotalBudget(String? value) {
    final amount = _parseAmount(value ?? '');

    if (value == null || value.trim().isEmpty) {
      return '총예산을 입력해 주세요.';
    }
    if (amount == null || amount <= 0) {
      return '총예산은 1원 이상의 금액으로 입력해 주세요.';
    }
    return null;
  }

  String? _validateSavingsGoal(String? value) {
    final amount = _parseAmount(value ?? '');
    final totalBudget = _parseAmount(_totalBudgetController.text);

    if (value == null || value.trim().isEmpty) {
      return '모을 돈을 입력해 주세요.';
    }
    if (amount == null || amount < 0) {
      return '모을 돈은 0원 이상의 금액으로 입력해 주세요.';
    }
    if (totalBudget != null && amount > totalBudget) {
      return '모을 돈은 총예산을 초과할 수 없습니다.';
    }
    return null;
  }

  void _completeSetup() {
    FocusScope.of(context).unfocus();

    final isValid = _formKey.currentState?.validate() ?? false;
    if (!isValid) {
      setState(() {
        _isCompleted = false;
        _availableMoney = null;
      });
      return;
    }

    final totalBudget = _parseAmount(_totalBudgetController.text)!;
    final savingsGoal = _parseAmount(_savingsGoalController.text)!;

    setState(() {
      _availableMoney = totalBudget - savingsGoal;
      _isCompleted = true;
    });
  }

  String _formatWon(int amount) {
    final digits = amount.toString();
    final buffer = StringBuffer();

    for (int i = 0; i < digits.length; i++) {
      buffer.write(digits[i]);
      final remaining = digits.length - i - 1;
      if (remaining > 0 && remaining % 3 == 0) {
        buffer.write(',');
      }
    }

    return '${buffer.toString()}원';
  }

  Widget _buildAmountField({
    required String label,
    required String hint,
    required TextEditingController controller,
    required String? Function(String?) validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: Color(0xFF26352E),
          ),
        ),
        const SizedBox(height: 9),
        TextFormField(
          controller: controller,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          validator: validator,
          onChanged: (_) {
            if (_isCompleted) {
              setState(() {
                _isCompleted = false;
                _availableMoney = null;
              });
            }
          },
          decoration: InputDecoration(
            hintText: hint,
            suffixText: '원',
            errorMaxLines: 2,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          '쓸 수 있는 돈',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        centerTitle: false,
        backgroundColor: const Color(0xFFF5F7F5),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 32),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8F1EC),
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '이번 달 소비 계획',
                            style: TextStyle(
                              color: Color(0xFF246B55),
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(height: 10),
                          Text(
                            '먼저 모을 돈을 빼고,\n실제로 쓸 수 있는 돈을 확인해요.',
                            style: TextStyle(
                              color: Color(0xFF1D3027),
                              fontSize: 23,
                              height: 1.35,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 28),
                    _buildAmountField(
                      label: '한 달 총예산',
                      hint: '예: 1,000,000',
                      controller: _totalBudgetController,
                      validator: _validateTotalBudget,
                    ),
                    const SizedBox(height: 22),
                    _buildAmountField(
                      label: '이번 달 모을 돈',
                      hint: '예: 300,000',
                      controller: _savingsGoalController,
                      validator: _validateSavingsGoal,
                    ),
                    const SizedBox(height: 22),
                    const Text(
                      '매월 예산 리셋일',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF26352E),
                      ),
                    ),
                    const SizedBox(height: 9),
                    DropdownButtonFormField<int>(
                      value: _resetDay,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.calendar_month_outlined),
                      ),
                      items: List.generate(
                        31,
                        (index) => DropdownMenuItem<int>(
                          value: index + 1,
                          child: Text('매월 ${index + 1}일'),
                        ),
                      ),
                      onChanged: (value) {
                        if (value != null) {
                          setState(() {
                            _resetDay = value;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 28),
                    SizedBox(
                      height: 54,
                      child: FilledButton(
                        onPressed: _completeSetup,
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF246B55),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                        ),
                        child: const Text(
                          '설정 완료',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    if (_isCompleted && _availableMoney != null) ...[
                      const SizedBox(height: 22),
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: const Color(0xFFD9E8DF),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Icon(
                                  Icons.check_circle,
                                  color: Color(0xFF246B55),
                                  size: 20,
                                ),
                                SizedBox(width: 7),
                                Text(
                                  '예산 설정이 완료되었어요!',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 15,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            const Text(
                              '앞으로 쓸 수 있는 돈',
                              style: TextStyle(
                                color: Color(0xFF68766E),
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              _formatWon(_availableMoney!),
                              style: const TextStyle(
                                color: Color(0xFF246B55),
                                fontSize: 29,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              '총예산 ${_formatWon(_parseAmount(_totalBudgetController.text)!)}'
                              '  ·  모을 돈 ${_formatWon(_parseAmount(_savingsGoalController.text)!)}'
                              '  ·  매월 $_resetDay일 리셋',
                              style: const TextStyle(
                                color: Color(0xFF68766E),
                                fontSize: 12,
                                height: 1.5,
                              ),
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              '※ 현재 결과는 화면 내 메모리에만 유지됩니다. '
                              '기기를 종료하거나 앱을 다시 실행하면 사라집니다.',
                              style: TextStyle(
                                color: Color(0xFF8A948E),
                                fontSize: 11,
                                height: 1.45,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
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
