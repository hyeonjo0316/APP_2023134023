import 'package:flutter/material.dart';

import '../controllers/dashboard_controller.dart';
import '../utils/formatters.dart';
import 'budget_setup_screen.dart';

/// Displays application settings, budget preview, and session data controls.
class SettingsScreen extends StatelessWidget {
  /// Creates a [SettingsScreen] connected to [controller].
  const SettingsScreen({super.key, required this.controller});

  /// Shared controller used to display and reset session expense records.
  final DashboardController controller;

  Future<void> _confirmClearExpenses(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('지출 기록 초기화'),
        content: const Text('현재 메모리에 저장된 모든 지출 내역을 삭제할까요?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('취소'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFD64B50),
            ),
            child: const Text('삭제'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    controller.clearExpenses();

    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('지출 내역을 모두 초기화했습니다.')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFFF5F6FA),
        title: const Row(
          children: [
            Icon(Icons.settings_rounded, color: Color(0xFF5267D8)),
            SizedBox(width: 8),
            Text('설정', style: TextStyle(fontWeight: FontWeight.w800)),
          ],
        ),
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: controller,
          builder: (context, _) {
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              children: [
                _SettingsTileCard(
                  icon: Icons.account_balance_wallet_outlined,
                  title: '예산 설정 화면 미리보기',
                  subtitle:
                      '현재 예시 예산 ${formatWon(controller.totalBudget)} · '
                      '고정 지출 ${formatWon(controller.savingsGoal)}',
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const BudgetSetupScreen(),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 12),
                _SettingsTileCard(
                  icon: Icons.delete_outline_rounded,
                  iconColor: const Color(0xFFD64B50),
                  title: '세션 지출 내역 초기화',
                  subtitle: controller.expenses.isEmpty
                      ? '삭제할 지출 내역이 없습니다.'
                      : '현재 ${controller.expenses.length}건의 지출이 메모리에 저장되어 있습니다.',
                  onTap: controller.expenses.isEmpty
                      ? null
                      : () => _confirmClearExpenses(context),
                ),
                const SizedBox(height: 12),
                const _SettingsTileCard(
                  icon: Icons.info_outline_rounded,
                  title: '데이터 저장 안내',
                  subtitle: '현재 버전은 외부 저장소 없이 앱 실행 중 메모리에만 데이터를 유지합니다.',
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SettingsTileCard extends StatelessWidget {
  const _SettingsTileCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.iconColor = const Color(0xFF5267D8),
    this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: iconColor.withValues(alpha: 0.10),
                child: Icon(icon, color: iconColor, size: 20),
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
                    const SizedBox(height: 4),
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
              if (onTap != null)
                const Icon(
                  Icons.chevron_right_rounded,
                  color: Color(0xFF9BA1B0),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
