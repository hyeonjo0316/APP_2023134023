import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:my_personal_app/app.dart';
import 'package:my_personal_app/controllers/dashboard_controller.dart';
import 'package:my_personal_app/models/expense.dart';
import 'package:my_personal_app/services/local_storage_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Monthly reset cycle calculation', () {
    test('computes cycle start dates including short and leap-year months', () {
      expect(
        DashboardController.cycleStartFor(DateTime(2026, 12, 9), 25),
        DateTime(2026, 11, 25),
      );
      expect(
        DashboardController.cycleStartFor(DateTime(2026, 12, 25), 25),
        DateTime(2026, 12, 25),
      );
      // Reset day 31 clamps to Feb 28 in non-leap years and Feb 29 in leap years.
      expect(
        DashboardController.cycleStartFor(DateTime(2026, 2, 27), 31),
        DateTime(2026, 1, 31),
      );
      expect(
        DashboardController.cycleStartFor(DateTime(2026, 2, 28), 31),
        DateTime(2026, 2, 28),
      );
      expect(
        DashboardController.cycleStartFor(DateTime(2024, 2, 29), 31),
        DateTime(2024, 2, 29),
      );
    });

    test('resets expenses, remainingMoney, and todayWastedMoney on reset day while preserving fixed budget', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      var now = DateTime(2026, 12, 24, 15, 0);
      final storage = LocalStorageService();

      final controller = DashboardController(
        totalBudget: 2000000,
        savingsGoal: 500000,
        resetDay: 25,
        lastResetCycleStart: DateTime(2026, 11, 25),
        storageService: storage,
        nowProvider: () => now,
      );
      addTearDown(controller.dispose);

      controller.addExpense(
        amount: 40000,
        memo: '야식',
        type: ExpenseType.wasted,
        pleaMemo: '참지 못했어요',
      );
      controller.addExpense(
        amount: 60000,
        memo: '장보기',
        type: ExpenseType.essential,
      );
      await controller.flushStorage();

      expect(controller.remainingMoney, 1400000);
      expect(controller.todayWastedMoney, 40000);
      expect(controller.checkMonthlyReset(), isFalse);

      // Advance clock to Dec 25 (reset day).
      now = DateTime(2026, 12, 25, 0, 5);
      final didReset = controller.checkMonthlyReset();
      await controller.flushStorage();

      expect(didReset, isTrue);
      expect(controller.totalBudget, 2000000);
      expect(controller.savingsGoal, 500000);
      expect(controller.resetDay, 25);
      expect(controller.expenses, isEmpty);
      expect(controller.remainingMoney, 1500000);
      expect(controller.todayWastedMoney, 0);
      expect(controller.totalWastedMoney, 0);
      expect(controller.lastResetCycleStart, DateTime(2026, 12, 25));

      // Verify reset state was persisted in SharedPreferences.
      final restored = await LocalStorageService().loadAppData();
      expect(restored.totalBudget, 2000000);
      expect(restored.savingsGoal, 500000);
      expect(restored.resetDay, 25);
      expect(restored.lastResetCycleStart, DateTime(2026, 12, 25));
      expect(restored.expenses, isEmpty);
    });
  });

  testWidgets(
    'allows configuring reset day in Settings and auto-resets on relaunch after reset day',
    (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      SharedPreferences.setMockInitialValues(<String, Object>{});
      var now = DateTime(2026, 12, 9, 14, 0);

      // 1. Initial setup with resetDay = 1 (default), then customize to 15th in Settings.
      await tester.pumpWidget(SpendableMoneyApp(nowProvider: () => now));
      await tester.pumpAndSettle();

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), '2000000');
      await tester.enterText(fields.at(1), '500000');
      await tester.pump();
      await tester.ensureVisible(find.text('시작하기'));
      await tester.tap(find.text('시작하기'));
      await tester.pumpAndSettle();

      // Add a wasted expense today.
      await tester.scrollUntilVisible(
        find.text('지출 저장'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      final expenseFields = find.byType(TextField);
      await tester.enterText(expenseFields.at(0), '25000');
      await tester.enterText(expenseFields.at(1), '카페');
      await tester.ensureVisible(find.text('낭비 지출'));
      await tester.tap(find.text('낭비 지출'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('지출 저장'));
      await tester.tap(find.text('지출 저장'));
      await tester.pumpAndSettle();

      if (find.byType(SnackBar).evaluate().isNotEmpty) {
        final msg = tester
            .widget<Text>(
              find
                  .descendant(
                    of: find.byType(SnackBar),
                    matching: find.byType(Text),
                  )
                  .first,
            )
            .data;
        fail('Unexpected SnackBar instead of WasteTrialDialog: $msg');
      }
      expect(find.text('변명 제출하고 저장하기'), findsOneWidget);
      await tester.enterText(find.byType(TextField).last, '그냥 마시고 싶었어요');
      await tester.ensureVisible(find.text('변명 제출하고 저장하기'));
      await tester.tap(find.text('변명 제출하고 저장하기'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('앞으로 쓸 수 있는 남은 돈'),
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text('1,475,000원'), findsOneWidget);
      expect(find.text('25,000원'), findsOneWidget);

      // Open Settings and change monthly reset day to 15th.
      await tester.tap(find.text('설정'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('매월 자동 초기화일'));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(DropdownButtonFormField<int>));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('매월 15일').last,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.text('매월 15일').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('저장'));
      await tester.pumpAndSettle();

      expect(find.text('매월 15일마다 쓸 수 있는 돈과 지출 내역을 초기화합니다.'), findsOneWidget);

      // 2. Relaunch on Dec 15: monthly reset clears expenses and restores 1,500,000원 & 0원.
      now = DateTime(2026, 12, 15, 9, 0);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        SpendableMoneyApp(
          key: const ValueKey('relaunch_after_reset'),
          nowProvider: () => now,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('1,500,000원'), findsOneWidget);
      expect(find.text('0원'), findsWidgets);
      expect(find.text('25,000원'), findsNothing);
    },
  );
}
