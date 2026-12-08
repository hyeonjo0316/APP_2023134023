import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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

    test('blocks finance app transfers, ads, events, and balance guides', () {
      final transfer = parser.parse(
        BankNotificationEvent(
          packageName: 'com.kakaobank.channel',
          appName: '카카오뱅크',
          title: '카카오뱅크',
          body: '홍길동님께 30,000원 송금 완료',
          receivedAt: DateTime(2026, 12, 8, 10, 0),
        ),
      );
      final accountTransfer = parser.parse(
        BankNotificationEvent(
          packageName: 'com.shinhan.sbanking',
          appName: '신한 SOL뱅크',
          title: '신한은행',
          body: '계좌 이체 100,000원 완료',
          receivedAt: DateTime(2026, 12, 8, 10, 1),
        ),
      );
      final adEvent = parser.parse(
        BankNotificationEvent(
          packageName: 'com.kbcard.cxh.appcard',
          appName: 'KB Pay',
          title: '[광고] KB국민카드 이벤트',
          body: '지금 결제하면 50,000원 캐시백 이벤트 혜택!',
          receivedAt: DateTime(2026, 12, 8, 10, 2),
        ),
      );
      final balanceGuide = parser.parse(
        BankNotificationEvent(
          packageName: 'com.kbstar.kbbank',
          appName: 'KB스타뱅킹',
          title: 'KB국민은행',
          body: '잔액 안내 현재 잔액 520,000원',
          receivedAt: DateTime(2026, 12, 8, 10, 3),
        ),
      );

      expect(transfer, isNull);
      expect(accountTransfer, isNull);
      expect(adEvent, isNull);
      expect(balanceGuide, isNull);
    });

    test(
      'allows genuine card/bank SMS alerts and blocks normal SMS chats/ads',
      () {
        final smsCardApproved = parser.parse(
          BankNotificationEvent(
            packageName: 'com.samsung.android.messaging',
            appName: '메시지',
            title: '1588-1688',
            body: '[OO카드] 5,000원 승인 완료',
            receivedAt: DateTime(2026, 12, 8, 11, 0),
          ),
        );
        final smsCheckCard = parser.parse(
          BankNotificationEvent(
            packageName: 'com.google.android.apps.messaging',
            appName: 'Messages',
            title: '1599-8000',
            body: '[OO은행] 체크카드 10,000원 사용',
            receivedAt: DateTime(2026, 12, 8, 11, 5),
          ),
        );
        final smsApprovalAmount = parser.parse(
          BankNotificationEvent(
            packageName: 'com.samsung.android.messaging',
            appName: '메시지',
            title: '1544-7000',
            body: '[OO카드] 승인 금액 25,000원',
            receivedAt: DateTime(2026, 12, 8, 11, 10),
          ),
        );
        final smsNormalFriend = parser.parse(
          BankNotificationEvent(
            packageName: 'com.samsung.android.messaging',
            appName: '메시지',
            title: '김민수',
            body: '아까 점심 15,000원 결제했어',
            receivedAt: DateTime(2026, 12, 8, 11, 15),
          ),
        );
        final smsAd = parser.parse(
          BankNotificationEvent(
            packageName: 'com.samsung.android.messaging',
            appName: '메시지',
            title: '1588-0000',
            body: '[Web발신] (광고) OO카드 50,000원 이벤트 안내',
            receivedAt: DateTime(2026, 12, 8, 11, 20),
          ),
        );

        expect(smsCardApproved, isNotNull);
        expect(smsCardApproved!.amount, 5000);
        expect(smsCheckCard, isNotNull);
        expect(smsCheckCard!.amount, 10000);
        expect(smsApprovalAmount, isNotNull);
        expect(smsApprovalAmount!.amount, 25000);
        expect(smsNormalFriend, isNull);
        expect(smsAd, isNull);
      },
    );

    test('blocks KakaoTalk normal chats and SNS apps while allowing official KakaoPay AlimTalk', () {
      final kakaoChatAmount = parser.parse(
        BankNotificationEvent(
          packageName: 'com.kakao.talk',
          appName: '카카오톡',
          title: '김철수',
          body: '오늘 커피 5,500원 냈어',
          receivedAt: DateTime(2026, 12, 8, 12, 0),
        ),
      );
      final kakaoChatPaymentWord = parser.parse(
        BankNotificationEvent(
          packageName: 'com.kakao.talk',
          appName: '카카오톡',
          title: '김철수',
          body: '아까 카드 15,000원 결제했어',
          receivedAt: DateTime(2026, 12, 8, 12, 1),
        ),
      );
      final kakaoOfficialPay = parser.parse(
        BankNotificationEvent(
          packageName: 'com.kakao.talk',
          appName: '카카오톡',
          title: '카카오페이',
          body: '[카카오페이] 14,500원 결제 완료 스타벅스',
          receivedAt: DateTime(2026, 12, 8, 12, 2),
        ),
      );
      final kakaoPayTransfer = parser.parse(
        BankNotificationEvent(
          packageName: 'com.kakao.talk',
          appName: '카카오톡',
          title: '카카오페이',
          body: '[카카오페이] 김철수님에게 20,000원 송금 완료',
          receivedAt: DateTime(2026, 12, 8, 12, 3),
        ),
      );
      final instagramAlert = parser.parse(
        BankNotificationEvent(
          packageName: 'com.instagram.android',
          appName: 'Instagram',
          title: 'user123',
          body: '결제 12,000원 확인해줘',
          receivedAt: DateTime(2026, 12, 8, 12, 4),
        ),
      );
      final unknownShoppingApp = parser.parse(
        BankNotificationEvent(
          packageName: 'com.coupang.mobile',
          appName: '쿠팡',
          title: '특가 할인',
          body: '오늘만 9,900원 결제 시 할인',
          receivedAt: DateTime(2026, 12, 8, 12, 5),
        ),
      );

      expect(kakaoChatAmount, isNull);
      expect(kakaoChatPaymentWord, isNull);
      expect(kakaoOfficialPay, isNotNull);
      expect(kakaoOfficialPay!.amount, 14500);
      expect(kakaoPayTransfer, isNull);
      expect(instagramAlert, isNull);
      expect(unknownShoppingApp, isNull);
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

  testWidgets(
    'imports native confirmed expenses saved while app was closed/backgrounded',
    (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);

      const channel = MethodChannel(
        'com.example.my_personal_app/bank_notifications',
      );
      var drained = false;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            if (call.method == 'consumeConfirmedExpenses') {
              if (drained) return const <Object?>[];
              drained = true;
              return <Map<String, Object>>[
                {
                  'amount': 18000,
                  'memo': '카카오뱅크 · 치킨',
                  'type': 'wasted',
                  'spentAt': DateTime(
                    2026,
                    12,
                    8,
                    19,
                    30,
                  ).millisecondsSinceEpoch,
                  'pleaMemo': '퇴근 후 유혹을 못 이김',
                },
                {
                  'amount': 5000,
                  'memo': 'KB Pay · 버스',
                  'type': 'essential',
                  'spentAt': DateTime(
                    2026,
                    12,
                    8,
                    8,
                    15,
                  ).millisecondsSinceEpoch,
                  'pleaMemo': '',
                },
              ];
            }
            if (call.method == 'isNotificationAccessEnabled' ||
                call.method == 'isOverlayPermissionGranted' ||
                call.method == 'isPostNotificationsGranted') {
              return true;
            }
            return const <Object?>[];
          });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null);
      });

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
      await tester.pumpAndSettle();

      // 700,000 - (18,000 + 5,000) = 677,000원, today's waste = 18,000원 (if same day)
      expect(find.text('677,000원'), findsOneWidget);
      expect(find.text('백그라운드 팝업에서 저장한 지출 2건을 불러왔습니다.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
