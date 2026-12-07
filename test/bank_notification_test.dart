import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:my_personal_app/models/bank_notification.dart';
import 'package:my_personal_app/screens/main_navigation_screen.dart';
import 'package:my_personal_app/services/bank_notification_parser.dart';
import 'package:my_personal_app/services/bank_notification_service.dart';
import 'package:my_personal_app/widgets/bank_expense_confirm_dialog.dart';
import 'package:my_personal_app/widgets/mobile_portrait_frame.dart';
import 'package:my_personal_app/widgets/waste_trial_dialog.dart';

void main() {
  const parser = BankNotificationParser();

  group('BankNotificationParser', () {
    test('parses withdrawal notification and ignores trailing balance', () {
      final parsed = parser.parse(
        BankNotificationEvent(
          packageName: 'com.kakaobank.channel',
          appName: '카카오뱅크',
          title: '[카카오뱅크] 입출금알림',
          body: '출금 15,000원 스타벅스 잔액 520,000원',
          receivedAt: DateTime(2026, 12, 7, 14, 30),
        ),
      );

      expect(parsed, isNotNull);
      expect(parsed!.amount, 15000);
      expect(parsed.bankName, '카카오뱅크');
      expect(parsed.memo, '카카오뱅크 · 스타벅스');
    });

    test('parses card approval notification with card digits and date', () {
      final parsed = parser.parse(
        BankNotificationEvent(
          packageName: 'com.kbcard.cxh.appcard',
          appName: 'KB Pay',
          title: 'KB국민카드',
          body: 'KB국민카드(1234) 12/07 13:15 승인 8,900원 배달의민족 일시불',
          receivedAt: DateTime(2026, 12, 7, 13, 15),
        ),
      );

      expect(parsed, isNotNull);
      expect(parsed!.amount, 8900);
      expect(parsed.memo, contains('배달의민족'));
    });

    test('ignores deposit notifications even when title mentions 입출금알림', () {
      final parsed = parser.parse(
        BankNotificationEvent(
          packageName: 'com.kakaobank.channel',
          appName: '카카오뱅크',
          title: '[카카오뱅크] 입출금알림',
          body: '입금 50,000원 홍길동 잔액 570,000원',
          receivedAt: DateTime(2026, 12, 7, 14, 30),
        ),
      );

      expect(parsed, isNull);
    });

    test('ignores approval cancellation and refund notifications', () {
      final cancelled = parser.parse(
        BankNotificationEvent(
          packageName: 'kr.co.samsungcard.mpocket',
          appName: '삼성카드',
          title: '삼성카드',
          body: '승인취소 12,000원 쿠팡',
          receivedAt: DateTime(2026, 12, 7, 14, 30),
        ),
      );

      expect(cancelled, isNull);
    });
  });

  testWidgets(
    'simulated bank notification shows confirm dialog and registers essential/wasted expense',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final service = BankNotificationService();
      addTearDown(service.dispose);

      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MobilePortraitFrame(child: child!),
          home: MainNavigationScreen(
            initialFixedIncome: 1000000,
            initialFixedExpense: 300000,
            bankNotificationService: service,
          ),
        ),
      );

      // Navigate to Settings and trigger simulated bank notification.
      await tester.tap(find.text('설정'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('은행 알림 수신 테스트'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('카카오뱅크 출금 15,000원 (스타벅스)'));
      await tester.pumpAndSettle();

      // Confirmation dialog asks user to choose 필수/낭비 before registering.
      expect(find.text('결제 알림을 지출로 등록할까요?'), findsOneWidget);
      expect(find.text('15,000원'), findsOneWidget);

      await tester.tap(find.text('필수 지출'));
      await tester.pump();
      await tester.tap(find.text('등록하기'));
      await tester.pumpAndSettle();

      // Switch back to Home tab and verify remaining balance decreased.
      await tester.tap(find.text('홈'));
      await tester.pumpAndSettle();
      expect(find.text('685,000원'), findsOneWidget);

      // Simulate another notification and register as 낭비 지출.
      service.simulateNotification(
        title: '토스',
        body: '결제 10,000원 야식',
        packageName: 'viva.republica.toss',
        appName: '토스',
      );
      await tester.pumpAndSettle();

      expect(find.text('결제 알림을 지출로 등록할까요?'), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find.byType(BankExpenseConfirmDialog),
          matching: find.text('낭비 지출'),
        ),
      );
      await tester.pump();
      await tester.tap(find.text('등록하기'));
      await tester.pumpAndSettle();

      expect(find.byType(BankExpenseConfirmDialog), findsNothing);
      expect(find.byType(WasteTrialDialog), findsOneWidget);
      // WasteTrialDialog prompts for one-line excuse.
      final pleaField = find.descendant(
        of: find.byType(WasteTrialDialog),
        matching: find.byType(TextField),
      );
      await tester.enterText(pleaField, '너무 배고파서 시켰습니다');
      await tester.ensureVisible(find.text('변명 제출하고 저장하기'));
      await tester.tap(find.text('변명 제출하고 저장하기'));
      await tester.pumpAndSettle();

      expect(find.text('675,000원'), findsOneWidget);
      expect(find.text('10,000원'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
