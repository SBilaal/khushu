import 'dart:async';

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

  static const _channelId = 'gentle-reminders';
  static const _channelName = 'Prayer reminders';
  static const _channelDescription =
      'Reminders at the times in your prayer plan.';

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
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDescription,
          importance: Importance.high,
          priority: Priority.high,
          category: AndroidNotificationCategory.reminder,
          actions: [
            for (final action in request.actions)
              AndroidNotificationAction(
                action.id,
                action.notificationLabel,
                showsUserInterface: false,
                cancelNotification: true,
              ),
          ],
        ),
        iOS: DarwinNotificationDetails(
          categoryIdentifier: _darwinCategoryId(request.trigger),
        ),
      ),
      androidScheduleMode: await exactTimingAllowed()
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
    );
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
