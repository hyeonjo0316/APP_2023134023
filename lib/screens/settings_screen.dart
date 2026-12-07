import 'dart:async';

import 'package:flutter/material.dart';

import '../controllers/dashboard_controller.dart';
import '../services/bank_notification_service.dart';
import '../utils/formatters.dart';
import 'fixed_budget_setup_screen.dart';

/// Displays application settings, bank notification controls, and session data
/// management options.
class SettingsScreen extends StatefulWidget {
  /// Creates a [SettingsScreen] connected to [controller].
  const SettingsScreen({
    super.key,
    required this.controller,
    this.bankNotificationService,
  });

  /// Shared controller used to display and reset session expense records.
  final DashboardController controller;

  /// Optional bank notification bridge used for permission status and testing.
  final BankNotificationService? bankNotificationService;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen>
    with WidgetsBindingObserver {
  bool _hasNotificationPermission = false;

  BankNotificationService? get _notificationService =>
      widget.bankNotificationService;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_refreshPermissionStatus());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_refreshPermissionStatus());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _refreshPermissionStatus() async {
    final service = _notificationService;
    if (service == null) return;
    final granted = await service.isPermissionGranted();
    if (!mounted) return;
    setState(() => _hasNotificationPermission = granted);
  }

  Future<void> _openFixedBudgetSetup() async {
    final result = await Navigator.of(context)
        .push<({int fixedIncome, int fixedExpense})>(
          MaterialPageRoute<({int fixedIncome, int fixedExpense})>(
            builder: (_) => FixedBudgetSetupScreen(
              initialFixedIncome: widget.controller.totalBudget,
              initialFixedExpense: widget.controller.savingsGoal,
              isInitialSetup: false,
            ),
          ),
        );

    if (result == null) return;
    widget.controller.updateFixedBudget(
      fixedIncome: result.fixedIncome,
      fixedExpense: result.fixedExpense,
    );

    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('고정 수입과 고정 지출을 업데이트했습니다.')));
  }

  Future<void> _openNotificationPermissionSettings() async {
    final service = _notificationService;
    if (service == null || !service.isAndroidSupported) {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Android 알림 접근 안내'),
          content: const Text(
            'NotificationListenerService는 Android 기기에서 동작합니다.\n'
            'Android 스마트폰에서는 [설정 > 알림 접근 허용]에서 '
            '"쓸 수 있는 돈 은행 알림 감지"를 켜면 은행 결제 알림이 자동으로 인식됩니다.\n\n'
            '현재 환경에서는 아래 "은행 알림 수신 테스트"로 동작을 바로 체험할 수 있습니다.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('확인'),
            ),
          ],
        ),
      );
      return;
    }

    final opened = await service.openPermissionSettings();
    if (!mounted || opened) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('알림 접근 설정 화면을 열지 못했습니다.')));
  }

  Future<void> _openNotificationTestDialog() async {
    final service = _notificationService;
    if (service == null) return;

    final sample = await showDialog<_NotificationTestSample>(
      context: context,
      builder: (_) => const _BankNotificationTestDialog(),
    );
    if (!mounted || sample == null) return;

    final parsed = service.simulateNotification(
      title: sample.title,
      body: sample.body,
      packageName: sample.packageName,
      appName: sample.appName,
    );

    if (parsed == null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('입금·취소 또는 금액 없는 알림이므로 지출에 등록하지 않았습니다.')),
        );
    }
  }

  Future<void> _confirmClearExpenses() async {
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
    widget.controller.clearExpenses();

    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('지출 내역을 모두 초기화했습니다.')));
  }

  String _permissionSubtitle() {
    final service = _notificationService;
    if (service == null || !service.isAndroidSupported) {
      return 'Android 기기에서 알림 접근 허용 시 은행 결제 알림을 자동 감지합니다.';
    }
    return _hasNotificationPermission
        ? '권한 허용됨 · 은행 결제 알림을 수신하면 확인 팝업이 자동으로 표시됩니다.'
        : '권한 필요 · 탭하여 Android 알림 접근 허용 설정으로 이동하세요.';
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
          listenable: widget.controller,
          builder: (context, _) {
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              children: [
                _SettingsTileCard(
                  icon: Icons.account_balance_wallet_outlined,
                  title: '고정 수입 · 고정 지출 수정',
                  subtitle:
                      '고정 수입 ${formatWon(widget.controller.totalBudget)} · '
                      '고정 지출 ${formatWon(widget.controller.savingsGoal)}',
                  onTap: _openFixedBudgetSetup,
                ),
                const SizedBox(height: 12),
                _SettingsTileCard(
                  icon: Icons.notifications_active_outlined,
                  iconColor: _hasNotificationPermission
                      ? const Color(0xFF159B75)
                      : const Color(0xFF5267D8),
                  title: '은행 알림 자동 인식 권한 설정',
                  subtitle: _permissionSubtitle(),
                  onTap: _openNotificationPermissionSettings,
                ),
                if (_notificationService != null) ...[
                  const SizedBox(height: 12),
                  _SettingsTileCard(
                    icon: Icons.science_outlined,
                    iconColor: const Color(0xFF159B75),
                    title: '은행 알림 수신 테스트',
                    subtitle: '가상 은행 결제/입금 알림을 보내 자동 파싱과 태그 선택 팝업을 확인합니다.',
                    onTap: _openNotificationTestDialog,
                  ),
                ],
                const SizedBox(height: 12),
                _SettingsTileCard(
                  icon: Icons.delete_outline_rounded,
                  iconColor: const Color(0xFFD64B50),
                  title: '세션 지출 내역 초기화',
                  subtitle: widget.controller.expenses.isEmpty
                      ? '삭제할 지출 내역이 없습니다.'
                      : '현재 ${widget.controller.expenses.length}건의 지출이 메모리에 저장되어 있습니다.',
                  onTap: widget.controller.expenses.isEmpty
                      ? null
                      : _confirmClearExpenses,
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

class _NotificationTestSample {
  const _NotificationTestSample({
    required this.title,
    required this.body,
    required this.packageName,
    required this.appName,
  });

  final String title;
  final String body;
  final String packageName;
  final String appName;
}

class _BankNotificationTestDialog extends StatefulWidget {
  const _BankNotificationTestDialog();

  @override
  State<_BankNotificationTestDialog> createState() =>
      _BankNotificationTestDialogState();
}

class _BankNotificationTestDialogState
    extends State<_BankNotificationTestDialog> {
  final TextEditingController _customController = TextEditingController(
    text: '출금 12,500원 스타벅스 강남점',
  );

  @override
  void dispose() {
    _customController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text(
        '은행 알림 수신 테스트',
        style: TextStyle(fontWeight: FontWeight.w800),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              '테스트할 알림 예시를 선택하거나 문구를 직접 입력하세요.',
              style: TextStyle(fontSize: 12, color: Color(0xFF7D8394)),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () => Navigator.pop(
                context,
                const _NotificationTestSample(
                  title: '[카카오뱅크] 입출금알림',
                  body: '출금 15,000원 스타벅스 잔액 520,000원',
                  packageName: 'com.kakaobank.channel',
                  appName: '카카오뱅크',
                ),
              ),
              child: const Text('카카오뱅크 출금 15,000원 (스타벅스)'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => Navigator.pop(
                context,
                const _NotificationTestSample(
                  title: 'KB국민카드',
                  body: 'KB국민카드(1234) 승인 8,900원 배달의민족 일시불',
                  packageName: 'com.kbcard.cxh.appcard',
                  appName: 'KB Pay',
                ),
              ),
              child: const Text('KB국민카드 승인 8,900원 (배달의민족)'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => Navigator.pop(
                context,
                const _NotificationTestSample(
                  title: '[카카오뱅크] 입출금알림',
                  body: '입금 50,000원 홍길동',
                  packageName: 'com.kakaobank.channel',
                  appName: '카카오뱅크',
                ),
              ),
              child: const Text('입금 50,000원 테스트 (무시 확인)'),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _customController,
              decoration: const InputDecoration(
                labelText: '직접 알림 문구 입력',
                hintText: '예: 결제 24,000원 올리브영',
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('닫기'),
        ),
        FilledButton(
          onPressed: () {
            final text = _customController.text.trim();
            if (text.isEmpty) return;
            Navigator.pop(
              context,
              _NotificationTestSample(
                title: '[모의 은행 알림]',
                body: text,
                packageName: 'com.kakaobank.channel',
                appName: '카카오뱅크',
              ),
            );
          },
          child: const Text('직접 문구 테스트'),
        ),
      ],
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
