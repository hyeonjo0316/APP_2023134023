import 'package:flutter/material.dart';

import '../controllers/dashboard_controller.dart';
import '../utils/formatters.dart';

/// Displays savings rewards and achievement badges earned during the session.
class RewardScreen extends StatelessWidget {
  /// Creates a [RewardScreen] reading reward eligibility from [controller].
  const RewardScreen({super.key, required this.controller});

  /// Shared controller used to evaluate budget and waste-free status.
  final DashboardController controller;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFFF5F6FA),
        title: const Row(
          children: [
            Icon(Icons.emoji_events_rounded, color: Color(0xFF5267D8)),
            SizedBox(width: 8),
            Text('리워드', style: TextStyle(fontWeight: FontWeight.w800)),
          ],
        ),
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: controller,
          builder: (context, _) {
            final isUnderBudget = !controller.isOverBudget;
            final isZeroWasteToday = controller.todayWastedMoney == 0;

            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              children: [
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF6673E8), Color(0xFF8C97F5)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '절약 리워드 현황',
                        style: TextStyle(color: Colors.white70, fontSize: 13),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        isUnderBudget ? '절약 목표 달성 가능!' : '예산 관리가 필요해요',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '현재 남은 소비 가능 금액: ${formatWon(controller.remainingMoney)}',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _RewardBadgeCard(
                  icon: Icons.verified_rounded,
                  title: '계획 소비 배지',
                  subtitle: '지출을 예산 한도 내로 유지하면 유지됩니다.',
                  achieved: isUnderBudget,
                ),
                const SizedBox(height: 12),
                _RewardBadgeCard(
                  icon: Icons.shield_outlined,
                  title: '무지출 낭비 방어',
                  subtitle: '오늘 낭비 지출 0원을 유지하면 획득합니다.',
                  achieved: isZeroWasteToday,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _RewardBadgeCard extends StatelessWidget {
  const _RewardBadgeCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.achieved,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool achieved;

  @override
  Widget build(BuildContext context) {
    final badgeColor = achieved
        ? const Color(0xFF5267D8)
        : const Color(0xFF9BA1B0);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: badgeColor.withValues(alpha: 0.12),
            child: Icon(icon, color: badgeColor),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF7D8394),
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: badgeColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              achieved ? '달성' : '미달성',
              style: TextStyle(
                color: badgeColor,
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
