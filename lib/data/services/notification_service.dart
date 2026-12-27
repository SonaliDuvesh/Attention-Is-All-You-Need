import 'dart:isolate';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../../domain/models/cooking_session.dart';
import 'database_service.dart';

typedef NotificationActionCallback = void Function(
  String sessionId,
  String? actionId,
);

const String _actionPortName = 'attention_notification_action_port';

@pragma('vm:entry-point')
Future<void> notificationTapBackground(NotificationResponse details) async {
  WidgetsFlutterBinding.ensureInitialized();

  final sessionId = details.payload;
  final actionId = details.actionId;
  if (sessionId == null || sessionId.isEmpty) return;

  final plugin = FlutterLocalNotificationsPlugin();
  await plugin.initialize(
    const InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    ),
  );

  final base = sessionId.hashCode & 0x0FFFFFFF;
  for (int i = 0; i < 16; i++) {
    await plugin.cancel((base ^ (i * 31)) & 0x7FFFFFFF);
  }
  await plugin.cancel((base ^ (999 * 31)) & 0x7FFFFFFF);

  final SendPort? mainPort =
      IsolateNameServer.lookupPortByName(_actionPortName);
  if (mainPort != null) {
    mainPort.send(<String, String?>{
      'sessionId': sessionId,
      'actionId': actionId,
    });
    return;
  }

  final db = DatabaseService();
  final active = await db.getActiveSessions();
  final session = active.where((s) => s.id == sessionId).firstOrNull;
  if (session == null) return;

  if (actionId == 'stop_alarm') {
    final completed = session.copyWith(
      status: CookingSessionStatus.completed,
      completedAtMs: () => DateTime.now().millisecondsSinceEpoch,
      targetEndTimeMs: () => null,
      remainingSecondsAtPause: 0,
    );
    await db.upsertSession(completed);
  } else if (actionId == 'snooze_2m') {
    const snoozeSec = 120;
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final snoozed = session.copyWith(
      status: CookingSessionStatus.running,
      remainingSecondsAtPause: snoozeSec,
      targetEndTimeMs: () => nowMs + (snoozeSec * 1000),
      escalatedCount: 0,
      lastAlertTimeMs: () => null,
    );
    await db.upsertSession(snoozed);
  }
}

class NotificationService {
  NotificationService() : _plugin = FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;
  NotificationActionCallback? onAction;
  ReceivePort? _actionReceivePort;

  static const String _stageChannelId = 'kitchen_stage_alerts';
  static const String _alarmChannelId = 'kitchen_alarm_alerts';

  Future<void> init({NotificationActionCallback? onNotificationAction}) async {
    onAction = onNotificationAction;
    if (_initialized || kIsWeb) {
      _initialized = true;
      return;
    }

    IsolateNameServer.removePortNameMapping(_actionPortName);
    _actionReceivePort?.close();
    _actionReceivePort = ReceivePort();
    IsolateNameServer.registerPortWithName(
      _actionReceivePort!.sendPort,
      _actionPortName,
    );
    _actionReceivePort!.listen((dynamic message) {
      if (message is Map) {
        final sessionId = message['sessionId'] as String?;
        final actionId = message['actionId'] as String?;
        if (sessionId != null && sessionId.isNotEmpty) {
          onAction?.call(sessionId, actionId);
        }
      }
    });

    tz.initializeTimeZones();

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidInit);

    await _plugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (details) {
        final payload = details.payload;
        if (payload != null && payload.isNotEmpty) {
          onAction?.call(payload, details.actionId);
        }
      },
      onDidReceiveBackgroundNotificationResponse: notificationTapBackground,
    );

    final launchDetails = await _plugin.getNotificationAppLaunchDetails();
    if (launchDetails?.didNotificationLaunchApp == true) {
      final response = launchDetails!.notificationResponse;
      final payload = response?.payload;
      if (payload != null && payload.isNotEmpty) {
        onAction?.call(payload, response?.actionId);
      }
    }

    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin != null) {
      await androidPlugin.requestNotificationsPermission();
      await androidPlugin.requestExactAlarmsPermission();

      await androidPlugin.createNotificationChannel(
        const AndroidNotificationChannel(
          _stageChannelId,
          'Cooking Stage Updates',
          description:
              'Brief popups when a dish moves to the next cooking stage.',
          importance: Importance.high,
        ),
      );

      await androidPlugin.createNotificationChannel(
        const AndroidNotificationChannel(
          _alarmChannelId,
          'Kitchen Readiness Alarms',
          description:
              'Persistent alarms when food is ready or needs attention.',
          importance: Importance.max,
          playSound: true,
          enableVibration: true,
        ),
      );
    }

    _initialized = true;
  }

  int _notifId(String sessionId, int index) {
    final base = sessionId.hashCode & 0x0FFFFFFF;
    return (base ^ (index * 31)) & 0x7FFFFFFF;
  }

  Future<void> scheduleSessionNotifications(CookingSession session) async {
    if (kIsWeb) return;
    await init();
    await cancelSessionNotifications(session);

    if (session.status != CookingSessionStatus.running ||
        session.targetEndTimeMs == null) {
      return;
    }

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final startMs =
        session.targetEndTimeMs! - (session.totalDurationSeconds * 1000);

    int cumulativeSec = 0;
    for (int i = 0; i < session.stages.length; i++) {
      final stage = session.stages[i];
      cumulativeSec += stage.durationSeconds;
      final isFinal = i == session.stages.length - 1;
      final triggerMs =
          isFinal ? session.targetEndTimeMs! : startMs + (cumulativeSec * 1000);

      if (triggerMs <= nowMs + 1000) continue;

      final scheduledDate = tz.TZDateTime.fromMillisecondsSinceEpoch(
        tz.local,
        triggerMs,
      );

      final title = isFinal
          ? '${session.dishName} is ready!'
          : '${session.dishName} • ${stage.name}';
      final body =
          isFinal ? session.completionMessage : stage.notificationMessage;

      await _scheduleZoned(
        id: _notifId(session.id, i),
        title: title,
        body: body,
        scheduledDate: scheduledDate,
        isFinalAlarm: isFinal,
        payload: session.id,
      );
    }
  }

  NotificationDetails _buildDetails({required bool isFinalAlarm}) {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        isFinalAlarm ? _alarmChannelId : _stageChannelId,
        isFinalAlarm ? 'Kitchen Readiness Alarms' : 'Cooking Stage Updates',
        importance: isFinalAlarm ? Importance.max : Importance.high,
        priority: isFinalAlarm ? Priority.max : Priority.high,
        category: isFinalAlarm
            ? AndroidNotificationCategory.alarm
            : AndroidNotificationCategory.status,
        timeoutAfter: isFinalAlarm ? null : 2500,
        ongoing: isFinalAlarm,
        autoCancel: !isFinalAlarm,
        fullScreenIntent: isFinalAlarm,
        actions: isFinalAlarm
            ? const [
                AndroidNotificationAction(
                  'stop_alarm',
                  'Stop Alarm',
                  showsUserInterface: false,
                  cancelNotification: true,
                ),
                AndroidNotificationAction(
                  'snooze_2m',
                  'Snooze +2m',
                  showsUserInterface: false,
                  cancelNotification: true,
                ),
              ]
            : null,
      ),
    );
  }

  Future<void> _scheduleZoned({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime scheduledDate,
    required bool isFinalAlarm,
    required String payload,
  }) async {
    final details = _buildDetails(isFinalAlarm: isFinalAlarm);

    try {
      await _plugin.zonedSchedule(
        id,
        title,
        body,
        scheduledDate,
        details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        payload: payload,
      );
    } catch (_) {
      await _plugin.zonedSchedule(
        id,
        title,
        body,
        scheduledDate,
        details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: payload,
      );
    }
  }

  Future<void> showImmediateAlert({
    required String sessionId,
    required String title,
    required String body,
    bool isAlarm = true,
  }) async {
    if (kIsWeb) return;
    await init();
    await _plugin.show(
      _notifId(sessionId, 999),
      title,
      body,
      _buildDetails(isFinalAlarm: isAlarm),
      payload: sessionId,
    );
  }

  Future<void> cancelSessionNotifications(CookingSession session) async {
    if (kIsWeb) return;
    await init();
    for (int i = 0; i < session.stages.length + 2; i++) {
      await _plugin.cancel(_notifId(session.id, i));
    }
    await _plugin.cancel(_notifId(session.id, 999));
  }
}
