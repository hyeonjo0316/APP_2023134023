//2023134023 김현조

# 쓸 수 있는 돈 - 최초 예산 설정 화면

## 적용 파일
- `lib/main.dart`
- `lib/screens/budget_setup_screen.dart`

## 적용 방법
기존 Flutter 프로젝트의 `lib/main.dart`를 교체하고,
`lib/screens/budget_setup_screen.dart` 파일을 새로 추가하세요.
기존 `pubspec.yaml`은 수정하지 않아도 됩니다.

## 실행
프로젝트 루트에서:
```bash
flutter pub get
flutter run
```

## 구현 범위
- 총예산, 모을 돈 입력
- 매월 리셋일 1~31일 선택
- 총예산 - 모을 돈 계산
- 빈칸, 0원 이하 총예산, 음수(숫자 입력기/입력 필터로 차단), 모을 돈 초과 검증
- 설정 완료 결과를 같은 화면에 표시

## 저장 관련
현재 값은 StatefulWidget의 메모리에만 있습니다.
SharedPreferences, SQLite, 서버, 로그인, 실제 월별 자동 리셋은 구현하지 않았습니다.
앱을 종료하거나 재실행하면 입력값과 결과가 유지되지 않습니다.
