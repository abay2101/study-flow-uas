import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

class PomodoroReminder {
  const PomodoroReminder(this.at, this.title, this.body);

  final DateTime at;
  final String title;
  final String body;
}

/// Uses absolute instants, so device time zones do not change the countdown.
List<PomodoroReminder> buildPomodoroReminders({
  required String name,
  required DateTime deadline,
  required bool isWork,
  required int currentRound,
  required int roundCount,
  required int workSeconds,
  required int restSeconds,
}) {
  final reminders = <PomodoroReminder>[];
  var at = deadline;
  var work = isWork;
  var round = currentRound;
  while (round <= roundCount) {
    final finished = !work && round == roundCount;
    reminders.add(
      PomodoroReminder(
        at,
        finished
            ? 'Sesi Pomodoro selesai'
            : work
            ? 'Waktu fokus selesai'
            : 'Waktu istirahat selesai',
        finished
            ? '$name: seluruh $roundCount putaran selesai. Kerja bagus!'
            : work
            ? '$name: waktunya istirahat (putaran $round dari $roundCount).'
            : '$name: lanjut fokus ke putaran ${round + 1} dari $roundCount.',
      ),
    );
    if (finished) break;
    if (!work) round++;
    work = !work;
    at = at.add(Duration(seconds: work ? workSeconds : restSeconds));
  }
  return reminders;
}

class PomodoroNotifications {
  static final instance = PomodoroNotifications();
  final _plugin = FlutterLocalNotificationsPlugin();
  Future<void> _queue = Future<void>.value();
  bool _initialized = false;
  static const _firstId = 4100;
  static const _lastId = 4121; // Maximum: eleven Work/Rest rounds.

  bool get _supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<T> _serialized<T>(Future<T> Function() operation) {
    final result = _queue.then((_) => operation());
    _queue = result.then<void>(
      (_) {},
      onError: (Object error, StackTrace stack) {},
    );
    return result;
  }

  Future<void> _initialize() async {
    if (_initialized) return;
    await _plugin.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('ic_stat_pomodoro'),
      ),
    );
    _initialized = true;
  }

  AndroidFlutterLocalNotificationsPlugin get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >()!;

  Future<void> _cancelPending() async {
    for (final request in await _plugin.pendingNotificationRequests()) {
      if (request.id >= _firstId && request.id <= _lastId) {
        await _plugin.cancel(request.id);
      }
    }
  }

  Future<String?> prepare() => _serialized(() async {
    if (!_supported) return null;
    try {
      await _initialize();
      final allowed = await _android.requestNotificationsPermission();
      if (allowed == false ||
          await _android.areNotificationsEnabled() == false) {
        return 'Notifikasi tidak diizinkan. Timer tetap berjalan tanpa pengingat. Aktifkan izin di pengaturan aplikasi untuk menerima pengingat.';
      }
      if (await _android.canScheduleExactNotifications() == false) {
        await _android.requestExactAlarmsPermission();
      }
      return null;
    } catch (error) {
      debugPrint('Gagal menyiapkan notifikasi Pomodoro: $error');
      return 'Pengingat belum tersedia. Timer tetap dapat digunakan.';
    }
  });

  Future<String?> replace(
    List<PomodoroReminder> reminders,
  ) => _serialized(() async {
    if (!_supported) return null;
    try {
      await _initialize();
      await _cancelPending();
      if (await _android.areNotificationsEnabled() == false) {
        return 'Notifikasi tidak diizinkan. Timer tetap berjalan tanpa pengingat.';
      }
      final exact = await _android.canScheduleExactNotifications() != false;
      var id = _firstId;
      for (final reminder in reminders) {
        if (!reminder.at.isAfter(DateTime.now())) continue;
        await _plugin.zonedSchedule(
          id++,
          reminder.title,
          reminder.body,
          tz.TZDateTime.from(reminder.at, tz.UTC),
          const NotificationDetails(
            android: AndroidNotificationDetails(
              'pomodoro_phases',
              'Pengingat Pomodoro',
              channelDescription:
                  'Pengingat akhir waktu fokus, istirahat, dan sesi Pomodoro.',
              importance: Importance.high,
              priority: Priority.high,
            ),
          ),
          // Phase endings are user-visible alarms; allow-while-idle
          // delivery was delayed on the tested Android device.
          androidScheduleMode: exact
              ? AndroidScheduleMode.alarmClock
              : AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
      return exact
          ? null
          : 'Izin alarm tepat waktu belum aktif. Pengingat dapat terlambat; timer tetap berjalan. Aktifkan Alarm & pengingat di pengaturan aplikasi.';
    } catch (error) {
      debugPrint('Gagal menjadwalkan notifikasi Pomodoro: $error');
      // Avoid leaving only some of the session reminders scheduled.
      try {
        await _cancelPending();
      } catch (_) {}
      return 'Pengingat gagal dijadwalkan. Timer tetap berjalan tanpa pengingat.';
    }
  });

  Future<void> cancelPending() => _serialized(() async {
    if (!_supported) return;
    try {
      await _initialize();
      await _cancelPending();
    } catch (error) {
      debugPrint('Gagal membatalkan pengingat Pomodoro: $error');
    }
  });
}
