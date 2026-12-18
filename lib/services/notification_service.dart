import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

/// Centralized local push notification service for StudyBuddy:
/// 1. Exam Countdown reminders (7d, 1d, 1h before, and at exam start)
/// 2. Focus Timer (Pomodoro) completion push alerts
/// 3. Study Planner sprint completion & task reminders
class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  bool _permissionRequested = false;

  static const int focusPomodoroId = 10001;
  static const int studySprintId = 20001;

  static const String _examChannelId = 'exam_countdown_channel';
  static const String _focusChannelId = 'focus_timer_channel';
  static const String _plannerChannelId = 'study_planner_channel';

  Future<void> init() async {
    if (_initialized) return;

    try {
      tz.initializeTimeZones();
      if (!kIsWeb) {
        try {
          final tzInfo = await FlutterTimezone.getLocalTimezone();
          tz.setLocalLocation(tz.getLocation(tzInfo.identifier));
        } catch (_) {
          // Fall back to default local location if platform channel unavailable
        }
      }

      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinInit = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );
      const linuxInit = LinuxInitializationSettings(
        defaultActionName: 'Open StudyBuddy',
      );
      const windowsInit = WindowsInitializationSettings(
        appName: 'StudyBuddy',
        appUserModelId: 'com.example.studybuddy.app',
        guid: 'd6c2d7c2-7f9a-4f13-b12e-9f2a8b1e4c01',
      );

      const settings = InitializationSettings(
        android: androidInit,
        iOS: darwinInit,
        macOS: darwinInit,
        linux: linuxInit,
        windows: windowsInit,
      );

      await _plugin.initialize(settings: settings);
      _initialized = true;
    } catch (e) {
      debugPrint('NotificationService init skipped: $e');
    }
  }

  Future<bool> requestPermissions() async {
    await init();
    if (!_initialized || kIsWeb) return false;
    if (_permissionRequested) return true;
    _permissionRequested = true;

    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        final androidImpl = _plugin
            .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin>();
        final granted = await androidImpl?.requestNotificationsPermission();
        return granted ?? true;
      } else if (defaultTargetPlatform == TargetPlatform.iOS) {
        final iosImpl = _plugin
            .resolvePlatformSpecificImplementation<
                IOSFlutterLocalNotificationsPlugin>();
        final granted = await iosImpl?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
        return granted ?? false;
      } else if (defaultTargetPlatform == TargetPlatform.macOS) {
        final macImpl = _plugin
            .resolvePlatformSpecificImplementation<
                MacOSFlutterLocalNotificationsPlugin>();
        final granted = await macImpl?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
        return granted ?? false;
      }
    } catch (e) {
      debugPrint('Notification permission error: $e');
    }
    return true;
  }

  NotificationDetails _buildDetails({
    required String channelId,
    required String channelName,
    required String channelDescription,
  }) {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: channelDescription,
        importance: Importance.high,
        priority: Priority.high,
        enableVibration: true,
        playSound: true,
      ),
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
      macOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
      windows: const WindowsNotificationDetails(),
    );
  }

  int _stableId(String key, {int offset = 0}) {
    // Keep ID within positive 31-bit signed integer range
    final base = (key.hashCode & 0x0FFFFFFF) * 10;
    return (base + offset) & 0x7FFFFFFF;
  }

  Future<void> _safeZonedSchedule({
    required int id,
    required DateTime when,
    required String title,
    required String body,
    required NotificationDetails details,
    String? payload,
  }) async {
    await requestPermissions();
    if (!_initialized || kIsWeb) return;
    if (!when.isAfter(DateTime.now())) return;

    final tzWhen = tz.TZDateTime.from(when, tz.local);

    try {
      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: tzWhen,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        payload: payload,
      );
    } catch (_) {
      // Fallback to inexact scheduling if exact alarms permission is denied on Android 14+
      try {
        await _plugin.zonedSchedule(
          id: id,
          title: title,
          body: body,
          scheduledDate: tzWhen,
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          payload: payload,
        );
      } catch (e) {
        debugPrint('Failed to schedule notification ($id): $e');
      }
    }
  }

  Future<void> showNow({
    required int id,
    required String title,
    required String body,
    required String channelId,
    required String channelName,
    required String channelDescription,
    String? payload,
  }) async {
    await requestPermissions();
    if (!_initialized) return;

    try {
      await _plugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: _buildDetails(
          channelId: channelId,
          channelName: channelName,
          channelDescription: channelDescription,
        ),
        payload: payload,
      );
    } catch (e) {
      debugPrint('Failed to show notification ($id): $e');
    }
  }

  Future<void> cancel(int id) async {
    if (!_initialized) return;
    try {
      await _plugin.cancel(id: id);
    } catch (_) {}
  }

  // ===========================================================================
  // 1. EXAM COUNTDOWN PUSH NOTIFICATIONS
  // ===========================================================================

  Future<int> scheduleExamReminders({
    required String syncId,
    required String courseId,
    required String courseName,
    required DateTime examDate,
  }) async {
    await cancelExamReminders(syncId);

    final label = courseId.isNotEmpty ? '$courseId · $courseName' : courseName;
    final details = _buildDetails(
      channelId: _examChannelId,
      channelName: 'Exam Countdown Reminders',
      channelDescription: 'Upcoming exam countdown alerts and reminders',
    );

    final reminders = <MapEntry<int, MapEntry<DateTime, String>>>[
      MapEntry(
        0,
        MapEntry(
          examDate.subtract(const Duration(days: 7)),
          '7 days left until $label. Time to start reviewing!',
        ),
      ),
      MapEntry(
        1,
        MapEntry(
          examDate.subtract(const Duration(days: 1)),
          'Tomorrow is your $label exam! Do a quick revision and rest well.',
        ),
      ),
      MapEntry(
        2,
        MapEntry(
          examDate.subtract(const Duration(hours: 1)),
          '$label exam starts in 1 hour. Stay calm and you\'ve got this!',
        ),
      ),
      MapEntry(
        3,
        MapEntry(
          examDate,
          'Your $label exam is starting now. Best of luck!',
        ),
      ),
    ];

    int scheduledCount = 0;
    final now = DateTime.now();
    for (final entry in reminders) {
      final targetTime = entry.value.key;
      if (targetTime.isAfter(now)) {
        await _safeZonedSchedule(
          id: _stableId('exam_$syncId', offset: entry.key),
          when: targetTime,
          title: '📚 Exam Countdown: $label',
          body: entry.value.value,
          details: details,
          payload: 'exam:$syncId',
        );
        scheduledCount++;
      }
    }
    return scheduledCount;
  }

  Future<void> cancelExamReminders(String syncId) async {
    for (int offset = 0; offset < 4; offset++) {
      await cancel(_stableId('exam_$syncId', offset: offset));
    }
  }

  // ===========================================================================
  // 2. FOCUS TIMER (POMODORO) PUSH NOTIFICATIONS
  // ===========================================================================

  Future<void> scheduleFocusTimerComplete(
    Duration remaining, {
    int? minutes,
  }) async {
    await cancel(focusPomodoroId);
    final details = _buildDetails(
      channelId: _focusChannelId,
      channelName: 'Focus Timer Alerts',
      channelDescription: 'Alerts when your Pomodoro focus timer finishes',
    );
    final body = minutes != null
        ? 'Your $minutes-minute focus session is complete! Take a short break to recharge.'
        : 'Great focus session! Take a 5-minute break to recharge.';
    await _safeZonedSchedule(
      id: focusPomodoroId,
      when: DateTime.now().add(remaining),
      title: '🎉 Pomodoro Focus Complete!',
      body: body,
      details: details,
      payload: 'focus_timer',
    );
  }

  Future<void> cancelFocusTimer() async {
    await cancel(focusPomodoroId);
  }

  Future<void> showFocusTimerCompleteNow({int? minutes}) async {
    await cancel(focusPomodoroId);
    final body = minutes != null
        ? 'Your $minutes-minute focus session is complete! Take a short break to recharge.'
        : 'Great focus session! Take a 5-minute break to recharge.';
    await showNow(
      id: focusPomodoroId,
      title: '🎉 Pomodoro Focus Complete!',
      body: body,
      channelId: _focusChannelId,
      channelName: 'Focus Timer Alerts',
      channelDescription: 'Alerts when your Pomodoro focus timer finishes',
      payload: 'focus_timer',
    );
  }

  // ===========================================================================
  // 3. STUDY PLANNER PUSH NOTIFICATIONS
  // ===========================================================================

  Future<void> scheduleStudySprintComplete({
    required String taskTitle,
    required Duration remaining,
  }) async {
    await cancel(studySprintId);
    final details = _buildDetails(
      channelId: _plannerChannelId,
      channelName: 'Study Planner Alerts',
      channelDescription: 'Study sprint completions and scheduled study task reminders',
    );
    await _safeZonedSchedule(
      id: studySprintId,
      when: DateTime.now().add(remaining),
      title: '🌟 Study Sprint Complete!',
      body: 'You completed "$taskTitle"! Great job staying focused.',
      details: details,
      payload: 'study_sprint',
    );
  }

  Future<void> cancelStudySprint() async {
    await cancel(studySprintId);
  }

  Future<void> showStudySprintCompleteNow(String taskTitle) async {
    await cancel(studySprintId);
    await showNow(
      id: studySprintId,
      title: '🌟 Study Sprint Complete!',
      body: 'You completed "$taskTitle"! Great job staying focused.',
      channelId: _plannerChannelId,
      channelName: 'Study Planner Alerts',
      channelDescription: 'Study sprint completions and scheduled study task reminders',
      payload: 'study_sprint',
    );
  }

  Future<void> scheduleStudyTaskReminder({
    required String taskId,
    required String taskTitle,
    required String subject,
    required DateTime reminderTime,
  }) async {
    await cancelStudyTaskReminder(taskId);
    final details = _buildDetails(
      channelId: _plannerChannelId,
      channelName: 'Study Planner Alerts',
      channelDescription: 'Study sprint completions and scheduled study task reminders',
    );
    await _safeZonedSchedule(
      id: _stableId('task_$taskId'),
      when: reminderTime,
      title: '📖 Study Reminder: $subject',
      body: 'Time to work on "$taskTitle". Let\'s start your focus sprint!',
      details: details,
      payload: 'study_task:$taskId',
    );
  }

  Future<void> cancelStudyTaskReminder(String taskId) async {
    await cancel(_stableId('task_$taskId'));
  }
}

