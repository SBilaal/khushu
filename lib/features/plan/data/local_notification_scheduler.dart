import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../domain/arrival.dart';
import '../domain/occurrence.dart';
import '../domain/plan_ports.dart';
import 'notification_action_handler.dart';

/// Gentle reminders as ordinary scheduled notifications with arrival actions.
///
/// On Android they are exact, idle-allowed alarms when the user allows
/// "Alarms & reminders"; otherwise inexact ones, which Android may deliver up
/// to about an hour late. Today says which (see [exactTimingAllowed]).
final class LocalNotificationScheduler implements ReminderScheduler {
  LocalNotificationScheduler([FlutterLocalNotificationsPlugin? plugin])
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  final StreamController<ReminderResponse> _responses =
      StreamController<ReminderResponse>.broadcast();
  Future<void>? _ready;

  // Android fixes a channel's importance when it is created, so each
  // presentation has its own channel.
  static const _gentleChannel = (
    id: 'reminders',
    name: 'Prayer reminders',
    description: 'Gentle reminders at the times in your prayer plan.',
    importance: Importance.defaultImportance,
    priority: Priority.defaultPriority,
  );
  static const _focusedChannel = (
    id: 'focused-reminders',
    name: 'Focused reminders',
    description:
        'Focused Arrival: full screen where allowed, otherwise a '
        'high-priority notification.',
    importance: Importance.max,
    priority: Priority.max,
  );

  /// The channel earlier versions created, removed on first use.
  static const _retiredChannelId = 'gentle-reminders';

  /// Implemented in `MainActivity.kt`.
  /// `MainActivity.kt`: lock-screen Arrival and what this phone allows.
  static const _device = MethodChannel('khushu/device');

  static String _darwinCategoryId(DeliveryTrigger trigger) =>
      'khushu.${trigger.name}';

  static final _darwinCategories = [
    for (final trigger in DeliveryTrigger.values)
      DarwinNotificationCategory(
        _darwinCategoryId(trigger),
        actions: [
          for (final action in trigger.actions)
            DarwinNotificationAction.plain(action.id, action.notificationLabel),
        ],
      ),
  ];

  @override
  Stream<ReminderResponse> get responses => _responses.stream;

  Future<void> _init() => _ready ??= _plugin
      .initialize(
        settings: InitializationSettings(
          android: const AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
            notificationCategories: _darwinCategories,
          ),
        ),
        onDidReceiveNotificationResponse: _onNotificationResponse,
        onDidReceiveBackgroundNotificationResponse:
            khushuBackgroundNotificationResponse,
      )
      .then((_) {});

  void _onNotificationResponse(NotificationResponse response) {
    final parsed = _parseResponse(response);
    if (parsed != null && !_responses.isClosed) {
      _responses.add(parsed);
    }
  }

  ReminderResponse? _parseResponse(NotificationResponse response) {
    if (response.notificationResponseType ==
        NotificationResponseType.notificationDismissed) {
      return null;
    }
    final payload = ReminderPayload.tryDecode(response.payload);
    if (payload == null) return null;
    final action =
        response.notificationResponseType ==
            NotificationResponseType.selectedNotificationAction
        ? ArrivalAction.tryById(response.actionId)
        : null;
    return ReminderResponse(payload: payload, action: action);
  }

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  IOSFlutterLocalNotificationsPlugin? get _ios => _plugin
      .resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin
      >();

  @override
  Future<ReminderResponse?> launchResponse() async {
    await _init();
    final details = await _plugin.getNotificationAppLaunchDetails();
    if (details == null || !details.didNotificationLaunchApp) return null;
    final response = details.notificationResponse;
    if (response == null) return null;
    return _parseResponse(response);
  }

  @override
  Future<void> schedule(ReminderRequest request) async {
    await _init();
    final scheduledDate = tz.TZDateTime.from(request.at, tz.UTC);
    if (!scheduledDate.isAfter(tz.TZDateTime.now(tz.UTC))) return;
    await _plugin.zonedSchedule(
      id: request.id,
      title: request.title,
      body: request.body,
      scheduledDate: scheduledDate,
      payload: request.payload.encode(),
      notificationDetails: NotificationDetails(
        android: await _androidDetails(request),
        iOS: DarwinNotificationDetails(
          // Discreet reminders carry no actions, so no action category.
          categoryIdentifier: request.actions.isEmpty
              ? null
              : _darwinCategoryId(request.trigger),
          // No time-sensitive entitlement, so Focused on iPhone is an
          // ordinary notification (the plan screen says so).
        ),
      ),
      androidScheduleMode: await exactTimingAllowed()
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  /// A Focused arrival uses the full-screen intent when Android allows it;
  /// otherwise, like other Focused reminders, a high-priority notification
  /// (Today and the plan say so). Gentle is a standard notification.
  Future<AndroidNotificationDetails> _androidDetails(
    ReminderRequest request,
  ) async {
    final presentation = request.presentation;
    final takeover = presentation == ReminderPresentation.takeover;
    final channel = presentation == ReminderPresentation.standard
        ? _gentleChannel
        : _focusedChannel;
    if (_android case final android? when !_retiredChannelDeleted) {
      _retiredChannelDeleted = true;
      await android.deleteNotificationChannel(channelId: _retiredChannelId);
    }
    return AndroidNotificationDetails(
      channel.id,
      channel.name,
      channelDescription: channel.description,
      importance: channel.importance,
      priority: channel.priority,
      category: takeover
          ? AndroidNotificationCategory.alarm
          : AndroidNotificationCategory.reminder,
      fullScreenIntent: takeover && await fullScreenAllowed(),
      actions: [
        for (final action in request.actions)
          AndroidNotificationAction(
            action.id,
            action.notificationLabel,
            showsUserInterface: false,
            cancelNotification: true,
          ),
      ],
    );
  }

  var _retiredChannelDeleted = false;

  @override
  Future<bool> fullScreenAllowed() async {
    if (_android == null) return false;
    try {
      return await _device.invokeMethod<bool>('canUseFullScreenIntent') ??
          false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<void> openFullScreenSettings() async {
    if (_android == null) return;
    try {
      // Native, so Xiaomi phones open their own lock-screen permissions.
      await _device.invokeMethod<void>('openFullScreenSettings');
    } on MissingPluginException {
      await _init();
      await _android?.requestFullScreenIntentPermission();
    }
  }

  @override
  Future<Set<BackgroundLimit>> backgroundLimits() async {
    if (_android == null) return const {};
    try {
      final names =
          await _device.invokeListMethod<String>('backgroundLimits') ??
          const [];
      return {
        for (final limit in BackgroundLimit.values)
          if (names.contains(limit.name)) limit,
      };
    } on MissingPluginException {
      return const {};
    }
  }

  @override
  Future<void> openBackgroundSettings(BackgroundLimit limit) async {
    if (_android == null) return;
    try {
      await _device.invokeMethod<void>('openBackgroundSettings', limit.name);
    } on MissingPluginException {
      // Not running in the app's activity (for example, in a test).
    }
  }

  @override
  Future<void> releaseLockScreen() async {
    if (_android == null) return;
    try {
      await _device.invokeMethod<void>('release');
    } on MissingPluginException {
      // Not running in the app's activity (for example, in a test).
    }
  }

  @override
  Future<void> cancel(int id) async {
    await _init();
    await _plugin.cancel(id: id);
  }

  @override
  Future<bool> notificationsAllowed() async {
    await _init();
    if (_android case final android?) {
      return await android.areNotificationsEnabled() ?? false;
    }
    if (_ios case final ios?) {
      return (await ios.checkPermissions())?.isEnabled ?? false;
    }
    return false;
  }

  @override
  Future<bool> requestPermission() async {
    await _init();
    if (_android case final android?) {
      return await android.requestNotificationsPermission() ?? false;
    }
    if (_ios case final ios?) {
      return await ios.requestPermissions(
            alert: true,
            badge: false,
            sound: true,
          ) ??
          false;
    }
    return false;
  }

  @override
  Future<void> openNotificationSettings() async {
    await _init();
    await (_android?.openAppNotificationSettings() ??
        _ios?.openAppNotificationSettings());
  }

  @override
  Future<bool> exactTimingAllowed() async {
    await _init();
    // iOS delivers at the scheduled time without any permission.
    if (_android case final android?) {
      return await android.canScheduleExactNotifications() ?? false;
    }
    return true;
  }

  @override
  Future<void> openExactTimingSettings() async {
    await _init();
    await _android?.requestExactAlarmsPermission();
  }

  void dispose() => _responses.close();
}
