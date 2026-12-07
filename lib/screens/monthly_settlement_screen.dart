import 'package:flutter/material.dart';

import '../controllers/dashboard_controller.dart';
import '../utils/formatters.dart';
import '../widgets/expense_history_section.dart';
import 'waste_court_screen.dart';

/// Displays the monthly settlement summary, usage gauge, and savings reward.
class MonthlySettlementScreen extends StatelessWidget {
  /// Creates a [MonthlySettlementScreen] backed by [controller].
  const MonthlySettlementScreen({
    super.key,
    required this.controller,
    this.onOpenRewards,
  });

  /// Shared controller providing monthly budget and spending metrics.
  final DashboardController controller;

  /// Optional callback invoked when the user taps the reward CTA button.
  final VoidCallback? onOpenRewards;

  void _openWasteCourt(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => WasteCourtScreen(controller: controller),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFFF5F6FA),
        title: const Row(
          children: [
            Icon(Icons.bar_chart_rounded, color: Color(0xFF5267D8)),
            SizedBox(width: 8),
            Text('이번 달 정산', style: TextStyle(fontWeight: FontWeight.w800)),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFE5E8F0)),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.calendar_month_outlined,
                    size: 15,
                    color: Color(0xFF5267D8),
                  ),
                  SizedBox(width: 4),
                  Text(
                    '이번 달',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF4A5064),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: controller,
          builder: (context, _) {
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              children: [
                _SettlementHeroCard(controller: controller),
                const SizedBox(height: 16),
                _ConsumptionSummaryCard(controller: controller),
                const SizedBox(height: 16),
                _SavingsRewardCard(
                  isOverBudget: controller.isOverBudget,
                  onCheckReward: onOpenRewards,
                ),
                const SizedBox(height: 24),
                ExpenseHistorySection(
                  expenses: controller.expenses,
                  onOpenWasteCourt: () => _openWasteCourt(context),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SettlementHeroCard extends StatelessWidget {
  const _SettlementHeroCard({required this.controller});

  final DashboardController controller;

  @override
  Widget build(BuildContext context) {
    final isOverBudget = controller.isOverBudget;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isOverBudget
              ? const [Color(0xFFB42332), Color(0xFFDC3545)]
              : const [Color(0xFF6673E8), Color(0xFF8C97F5)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: (isOverBudget ? Colors.red : const Color(0xFF5267D8))
                .withValues(alpha: 0.20),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.22),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.account_balance_wallet_rounded,
              color: Colors.white,
              size: 30,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            isOverBudget ? '이번 달 예산을 초과했어요' : '이번 달도 수고했어요! ✨',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            formatWon(controller.remainingMoney),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 34,
              fontWeight: FontWeight.w900,
              letterSpacing: -1,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            isOverBudget ? '남은 기간 동안 지출을 점검해 보세요!' : '이번 달에 이만큼을 아낄 수 있어요!',
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.94),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _HeroMetricItem(
                    icon: Icons.wallet_outlined,
                    iconColor: const Color(0xFF5267D8),
                    label: '고정 수입',
                    value: formatWon(controller.totalBudget),
                  ),
                ),
                Container(width: 1, height: 30, color: const Color(0xFFE4E7F0)),
                Expanded(
                  child: _HeroMetricItem(
                    icon: Icons.savings_outlined,
                    iconColor: const Color(0xFF6B77E6),
                    label: '고정 지출',
                    value: formatWon(controller.savingsGoal),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroMetricItem extends StatelessWidget {
  const _HeroMetricItem({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        CircleAvatar(
          radius: 16,
          backgroundColor: iconColor.withValues(alpha: 0.12),
          child: Icon(icon, color: iconColor, size: 17),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(fontSize: 11, color: Color(0xFF777D8B)),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  maxLines: 1,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF282E42),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ConsumptionSummaryCard extends StatelessWidget {
  const _ConsumptionSummaryCard({required this.controller});

  final DashboardController controller;

  @override
  Widget build(BuildContext context) {
    final usagePercent = (controller.usageRatio * 100).round();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.emoji_events_rounded,
                color: Color(0xFF5267D8),
                size: 20,
              ),
              SizedBox(width: 8),
              Text(
                '이번 달 소비 요약',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              SizedBox(
                width: 96,
                height: 96,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 88,
                      height: 88,
                      child: CircularProgressIndicator(
                        value: controller.usageRatio,
                        strokeWidth: 10,
                        backgroundColor: const Color(0xFFE9ECF6),
                        valueColor: AlwaysStoppedAnimation<Color>(
                          controller.isOverBudget
                              ? const Color(0xFFD64B50)
                              : const Color(0xFF6673E8),
                        ),
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$usagePercent%',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF282E42),
                          ),
                        ),
                        const Text(
                          '사용률',
                          style: TextStyle(
                            fontSize: 10,
                            color: Color(0xFF7D8394),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  children: [
                    _LegendAmountRow(
                      dotColor: const Color(0xFF6673E8),
                      label: '사용한 금액',
                      amount: formatWon(controller.totalSpent),
                    ),
                    const SizedBox(height: 10),
                    _LegendAmountRow(
                      dotColor: const Color(0xFFD5D9E6),
                      label: '남은 금액',
                      amount: formatWon(controller.remainingMoney),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3F4FC),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        controller.isOverBudget
                            ? '💡 예산을 초과했어요. 지출 내역을 점검해요!'
                            : '💡 이번 달에는 계획적으로 소비했어요! 😊',
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xFF4F566B),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LegendAmountRow extends StatelessWidget {
  const _LegendAmountRow({
    required this.dotColor,
    required this.label,
    required this.amount,
  });

  final Color dotColor;
  final String label;
  final String amount;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: Color(0xFF6D7384)),
        ),
        const Spacer(),
        Text(
          amount,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: Color(0xFF282E42),
          ),
        ),
      ],
    );
  }
}

class _SavingsRewardCard extends StatelessWidget {
  const _SavingsRewardCard({required this.isOverBudget, this.onCheckReward});

  final bool isOverBudget;
  final VoidCallback? onCheckReward;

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
          const Row(
            children: [
              Icon(Icons.star_rounded, color: Color(0xFF5267D8), size: 22),
              SizedBox(width: 6),
              Text(
                '절약 보상',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF7B84F0), Color(0xFF9EA5F8)],
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Text(
                  '쿠폰',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 15,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isOverBudget ? '절약 재도전 중!' : '절약 성공!',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isOverBudget
                          ? '예산 내 소비로 다시 도전해 보세요!'
                          : '다음 달에도 더 큰 혜택을 받아보세요!',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF777D8B),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton(
              onPressed: onCheckReward,
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF6673E8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('확인하기', style: TextStyle(fontWeight: FontWeight.w800)),
                  SizedBox(width: 4),
                  Icon(Icons.chevron_right_rounded, size: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
