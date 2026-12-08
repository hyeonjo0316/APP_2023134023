import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:my_personal_app/app.dart';

void main() {
  testWidgets(
    'app starts on FixedBudgetSetupScreen and applies values to dashboard',
    (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      await tester.pumpWidget(const SpendableMoneyApp());
      await tester.pumpAndSettle();

      expect(find.text('고정 수입'), findsOneWidget);
      expect(find.text('고정 지출'), findsOneWidget);
      expect(find.text('시작하기'), findsOneWidget);

      final fields = find.byType(TextFormField);
      expect(fields, findsNWidgets(2));

      // Empty submit shows validation errors.
      await tester.ensureVisible(find.text('시작하기'));
      await tester.tap(find.text('시작하기'));
      await tester.pumpAndSettle();
      expect(find.text('고정 수입을 입력해 주세요.'), findsOneWidget);

      // Fixed expense greater than fixed income shows validation error.
      await tester.enterText(fields.at(0), '1000000');
      await tester.enterText(fields.at(1), '1200000');
      await tester.pump();
      await tester.ensureVisible(find.text('시작하기'));
      await tester.tap(find.text('시작하기'));
      await tester.pumpAndSettle();
      expect(find.text('고정 지출은 고정 수입을 초과할 수 없습니다.'), findsOneWidget);

      // Valid input calculates preview and navigates to dashboard.
      await tester.enterText(fields.at(0), '2500000');
      await tester.enterText(fields.at(1), '700000');
      await tester.pump();
      expect(find.text('1,800,000원'), findsOneWidget);

      await tester.ensureVisible(find.text('시작하기'));
      await tester.tap(find.text('시작하기'));
      await tester.pumpAndSettle();

      expect(find.text('앞으로 쓸 수 있는 남은 돈'), findsOneWidget);
      expect(find.text('1,800,000원'), findsOneWidget);
      expect(find.text('2,500,000원'), findsOneWidget);
      expect(find.text('700,000원'), findsOneWidget);

      // Navigate to Settings tab and update fixed budget values.
      await tester.tap(find.text('설정'));
      await tester.pumpAndSettle();

      expect(find.text('고정 수입 · 고정 지출 수정'), findsOneWidget);
      await tester.tap(find.text('고정 수입 · 고정 지출 수정'));
      await tester.pumpAndSettle();

      final editFields = find.byType(TextFormField);
      await tester.enterText(editFields.at(0), '3000000');
      await tester.enterText(editFields.at(1), '500000');
      await tester.pump();

      await tester.ensureVisible(find.text('저장하기'));
      await tester.tap(find.text('저장하기'));
      await tester.pumpAndSettle();

      expect(find.text('고정 수입 3,000,000원 · 고정 지출 500,000원'), findsOneWidget);
    },
  );
}
