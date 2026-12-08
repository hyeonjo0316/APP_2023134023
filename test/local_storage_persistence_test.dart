import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:my_personal_app/app.dart';
import 'package:my_personal_app/controllers/dashboard_controller.dart';
import 'package:my_personal_app/models/expense.dart';
import 'package:my_personal_app/services/local_storage_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Expense JSON serialization', () {
    test('round-trips essential and wasted expenses cleanly', () {
      final wasted = Expense(
        amount: 12000,
        memo: '야식 치킨',
        type: ExpenseType.wasted,
        spentAt: DateTime(2026, 12, 8, 22, 15),
        pleaMemo: '야근 후 보상 심리',
      );

      final restored = Expense.fromJson(wasted.toJson());
      expect(restored.amount, 12000);
      expect(restored.memo, '야식 치킨');
      expect(restored.type, ExpenseType.wasted);
      expect(restored.spentAt, DateTime(2026, 12, 8, 22, 15));
      expect(restored.pleaMemo, '야근 후 보상 심리');
    });
  });

  group('LocalStorageService', () {
    test('returns default values when SharedPreferences is empty', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final storage = LocalStorageService();

      final data = await storage.loadAppData();
      expect(data.hasBudgetSetup, isFalse);
      expect(data.totalBudget, LocalStorageService.defaultTotalBudget);
      expect(data.savingsGoal, LocalStorageService.defaultSavingsGoal);
      expect(data.expenses, isEmpty);
    });

    test('persists budget and expenses across service instances', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final writer = LocalStorageService();
      final controller = DashboardController(storageService: writer);
      addTearDown(controller.dispose);

      controller.updateFixedBudget(fixedIncome: 3000000, fixedExpense: 800000);
      controller.addExpense(
        amount: 15000,
        memo: '점심 식사',
        type: ExpenseType.essential,
      );
      controller.addExpense(
        amount: 9000,
        memo: '디저트',
        type: ExpenseType.wasted,
        pleaMemo: '당 충전이 필요했어요',
      );
      await controller.flushStorage();

      final reader = LocalStorageService();
      final restored = await reader.loadAppData();

      expect(restored.hasBudgetSetup, isTrue);
      expect(restored.totalBudget, 3000000);
      expect(restored.savingsGoal, 800000);
      expect(restored.expenses, hasLength(2));
      expect(restored.expenses.first.amount, 9000);
      expect(restored.expenses.first.memo, '디저트');
      expect(restored.expenses.first.type, ExpenseType.wasted);
      expect(restored.expenses.first.pleaMemo, '당 충전이 필요했어요');
      expect(restored.expenses.last.amount, 15000);
      expect(restored.expenses.last.type, ExpenseType.essential);
    });

    test('handles corrupted JSON safely without throwing', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'spendable_money_budget_v1': '{broken json',
        'spendable_money_expenses_v1': 'not a list',
      });
      final storage = LocalStorageService();

      final data = await storage.loadAppData();
      expect(data.hasBudgetSetup, isFalse);
      expect(data.totalBudget, LocalStorageService.defaultTotalBudget);
      expect(data.savingsGoal, LocalStorageService.defaultSavingsGoal);
      expect(data.expenses, isEmpty);
    });
  });

  testWidgets(
    'restores saved budget, expenses, settlement, and rewards after restart',
    (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      SharedPreferences.setMockInitialValues(<String, Object>{});

      // 1. First launch: complete initial fixed budget setup.
      await tester.pumpWidget(const SpendableMoneyApp());
      await tester.pumpAndSettle();

      final setupFields = find.byType(TextFormField);
      await tester.enterText(setupFields.at(0), '2000000');
      await tester.enterText(setupFields.at(1), '500000');
      await tester.pump();
      await tester.ensureVisible(find.text('시작하기'));
      await tester.tap(find.text('시작하기'));
      await tester.pumpAndSettle();

      // Add an essential expense on DashboardScreen.
      await tester.scrollUntilVisible(
        find.text('지출 저장'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      final formFields = find.byType(TextField);
      await tester.enterText(formFields.at(0), '100000');
      await tester.enterText(formFields.at(1), '장보기');
      await tester.tap(find.text('필수 지출'));
      await tester.pump();
      await tester.ensureVisible(find.text('지출 저장'));
      await tester.tap(find.text('지출 저장'));
      await tester.pumpAndSettle();

      // Scroll back up to verify remaining balance card.
      await tester.scrollUntilVisible(
        find.text('앞으로 쓸 수 있는 남은 돈'),
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text('1,400,000원'), findsOneWidget);

      // 2. Simulate full app restart by rebuilding a fresh SpendableMoneyApp.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        const SpendableMoneyApp(key: ValueKey('relaunch')),
      );
      await tester.pumpAndSettle();

      // Skips FixedBudgetSetupScreen and shows Dashboard with restored balance.
      expect(find.text('시작하기'), findsNothing);
      expect(find.text('앞으로 쓸 수 있는 남은 돈'), findsOneWidget);
      expect(find.text('1,400,000원'), findsOneWidget);
      expect(find.text('2,000,000원'), findsOneWidget);
      expect(find.text('500,000원'), findsOneWidget);

      // Check MonthlySettlementScreen reflects restored data.
      await tester.tap(find.text('통계'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('장보기'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      expect(find.text('장보기'), findsOneWidget);
      expect(find.text('-100,000원'), findsOneWidget);

      // Check RewardScreen reflects restored status.
      await tester.tap(find.text('리워드'));
      await tester.pumpAndSettle();
      expect(find.text('현재 남은 소비 가능 금액: 1,400,000원'), findsOneWidget);
      expect(find.text('달성'), findsNWidgets(2));

      // Clear expenses in Settings and verify budget remains saved after restart.
      await tester.tap(find.text('설정'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('세션 지출 내역 초기화'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('삭제'));
      await tester.pumpAndSettle();

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        const SpendableMoneyApp(key: ValueKey('relaunch_2')),
      );
      await tester.pumpAndSettle();

      expect(find.text('1,500,000원'), findsOneWidget);
    },
  );
}
