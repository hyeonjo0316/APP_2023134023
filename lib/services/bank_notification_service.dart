import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/bank_notification.dart';
import 'bank_notification_parser.dart';

/// Bridges Android's `NotificationListenerService` with Flutter and exposes
/// parsed expense notifications plus simulation helpers for testing.
class BankNotificationService {
  /// Creates a [BankNotificationService] using an optional custom parser.
  BankNotificationService({this._parser = const BankNotificationParser()});

  static const MethodChannel _methodChannel = MethodChannel(
    'com.example.my_personal_app/bank_notifications',
  );
  static const EventChannel _eventChannel = EventChannel(
    'com.example.my_personal_app/bank_notifications_stream',
  );

  final BankNotificationParser _parser;
  final StreamController<ParsedBankExpense> _expenseController =
      StreamController<ParsedBankExpense>.broadcast();

  StreamSubscription<dynamic>? _platformSubscription;
  bool _initialized = false;

  /// Whether native notification listener APIs are supported on this platform.
  bool get isAndroidSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Broadcast stream of parsed withdrawal/payment expenses from notifications.
  Stream<ParsedBankExpense> get expenseStream => _expenseController.stream;

  /// Starts listening to native Android bank notification events and drains
  /// any notifications queued while Flutter was inactive.
  Future<void> start() async {
    if (_initialized) return;
    _initialized = true;

    if (!isAndroidSupported) return;

    try {
      _platformSubscription = _eventChannel.receiveBroadcastStream().listen(
        _handleRawEvent,
        onError: (_) {},
      );
      await drainPendingExpenses();
    } on MissingPluginException {
      // Ignored in tests or environments without the Android host channel.
    } on PlatformException {
      // Ignored if host channel is temporarily unavailable.
    }
  }

  /// Checks whether the user has granted Android Notification Access to this
  /// app's `NotificationListenerService`.
  Future<bool> isPermissionGranted() async {
    if (!isAndroidSupported) return false;
    try {
      final granted = await _methodChannel.invokeMethod<bool>(
        'isNotificationAccessEnabled',
      );
      return granted ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  /// Opens Android's Notification Access settings screen so the user can
  /// enable notification reading for this app.
  Future<bool> openPermissionSettings() async {
    if (!isAndroidSupported) return false;
    try {
      final opened = await _methodChannel.invokeMethod<bool>(
        'openNotificationAccessSettings',
      );
      return opened ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  /// Fetches any queued Android notifications received while the Flutter
  /// engine was backgrounded or detached, emitting parsed expenses to
  /// [expenseStream].
  Future<List<ParsedBankExpense>> drainPendingExpenses() async {
    if (!isAndroidSupported) return const [];
    try {
      final rawItems = await _methodChannel.invokeMethod<List<Object?>>(
        'consumePendingNotifications',
      );
      if (rawItems == null || rawItems.isEmpty) return const [];

      final parsedItems = <ParsedBankExpense>[];
      for (final raw in rawItems) {
        if (raw is! Map<Object?, Object?>) continue;
        final event = BankNotificationEvent.fromMap(raw);
        final parsed = _parser.parse(event);
        if (parsed != null) {
          parsedItems.add(parsed);
          _expenseController.add(parsed);
        }
      }
      return parsedItems;
    } on MissingPluginException {
      return const [];
    } on PlatformException {
      return const [];
    }
  }

  /// Simulates receiving a banking notification and emits it to [expenseStream]
  /// if it parses as a valid expense.
  ///
  /// Returns the parsed [ParsedBankExpense], or `null` if ignored.
  ParsedBankExpense? simulateNotification({
    required String title,
    required String body,
    String packageName = 'com.kakaobank.channel',
    String appName = '카카오뱅크',
  }) {
    final event = BankNotificationEvent(
      packageName: packageName,
      appName: appName,
      title: title,
      body: body,
      receivedAt: DateTime.now(),
    );
    final parsed = _parser.parse(event);
    if (parsed != null && !_expenseController.isClosed) {
      _expenseController.add(parsed);
    }
    return parsed;
  }

  void _handleRawEvent(dynamic raw) {
    if (raw is! Map<Object?, Object?>) return;
    final event = BankNotificationEvent.fromMap(raw);
    final parsed = _parser.parse(event);
    if (parsed != null && !_expenseController.isClosed) {
      _expenseController.add(parsed);
    }
  }

  /// Releases stream and platform subscriptions.
  Future<void> dispose() async {
    await _platformSubscription?.cancel();
    await _expenseController.close();
  }
}
