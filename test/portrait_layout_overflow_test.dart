import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:my_personal_app/controllers/dashboard_controller.dart';
import 'package:my_personal_app/models/expense.dart';
import 'package:my_personal_app/screens/dashboard_screen.dart';
import 'package:my_personal_app/screens/judge_review_screen.dart';
import 'package:my_personal_app/screens/waste_court_screen.dart';
import 'package:my_personal_app/widgets/mobile_portrait_frame.dart';

void main() {
  testWidgets(
    'DashboardScreen, WasteCourtScreen, and JudgeReviewScreen fit 9:16 frame without overflow',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final controller = DashboardController(
        totalBudget: 12500000,
        savingsGoal: 3500000,
      );
      addTearDown(controller.dispose);

      for (var i = 0; i < 5; i++) {
        controller.addExpense(
          amount: 125000 + i * 1000,
          memo: '야식 배달 및 충동 구매 테스트 ${i + 1}',
          type: ExpenseType.wasted,
          pleaMemo: '정말 배고파서 참을 수 없었던 소비였습니다.',
        );
      }

      // 1. DashboardScreen (BalanceCard + TodayWasteCard)
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MobilePortraitFrame(child: child!),
          home: DashboardScreen(controller: controller),
        ),
      );
      expect(find.text('앞으로 쓸 수 있는 남은 돈'), findsOneWidget);
      expect(find.text('오늘 낭비한 돈'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // 2. WasteCourtScreen
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MobilePortraitFrame(child: child!),
          home: WasteCourtScreen(controller: controller),
        ),
      );
      expect(find.text('낭비 지출 재판소'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // 3. JudgeReviewScreen (wait past 1500ms + 1200ms intro timers)
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MobilePortraitFrame(child: child!),
          home: JudgeReviewScreen(
            wastedExpenses: controller.wastedExpenses,
            totalWastedCount: controller.wastedExpenses.length,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 1600));
      await tester.pump(const Duration(milliseconds: 1300));
      await tester.pumpAndSettle();

      expect(find.text('판사님의 낭비 점검'), findsOneWidget);
      expect(find.textContaining('변명:'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
