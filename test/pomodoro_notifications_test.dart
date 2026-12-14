import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:study_flow/services/pomodoro_notifications.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('dexterous.com/flutter/local_notifications');
  final calls = <MethodCall>[];
  var allowed = true;
  var exact = true;
  var failSchedule = false;
  final pending = <int>{};

  setUp(() {
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    calls.clear();
    pending.clear();
    allowed = true;
    exact = true;
    failSchedule = false;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          switch (call.method) {
            case 'initialize':
              return true;
            case 'requestNotificationsPermission':
            case 'areNotificationsEnabled':
              return allowed;
            case 'canScheduleExactNotifications':
            case 'requestExactAlarmsPermission':
              return exact;
            case 'pendingNotificationRequests':
              return pending
                  .map(
                    (id) => {'id': id, 'title': '', 'body': '', 'payload': ''},
                  )
                  .toList();
            case 'zonedSchedule':
              if (failSchedule && pending.isNotEmpty) {
                throw PlatformException(code: 'schedule_failed');
              }
              pending.add((call.arguments as Map)['id'] as int);
              return null;
            case 'cancel':
              pending.remove((call.arguments as Map)['id']);
              return null;
          }
          return null;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  List<PomodoroReminder> plan({
    int rounds = 2,
    bool work = true,
    int round = 1,
  }) => buildPomodoroReminders(
    name: 'Belajar',
    deadline: DateTime.now().add(const Duration(minutes: 1)),
    isWork: work,
    currentRound: round,
    roundCount: rounds,
    workSeconds: 60,
    restSeconds: 120,
  );

  test(
    'Plans every phase and one final completion, including maximum loops',
    () {
      for (final rounds in [1, 2, 3, 11]) {
        final reminders = plan(rounds: rounds);
        expect(reminders.length, rounds * 2);
        expect(reminders.first.title, 'Waktu fokus selesai');
        expect(reminders.last.title, 'Sesi Pomodoro selesai');
        expect(
          reminders.where((r) => r.title == 'Sesi Pomodoro selesai').length,
          1,
        );
        expect(
          reminders.last.at.difference(reminders.first.at).inSeconds,
          (rounds - 1) * 180 + 120,
        );
      }
      final fromRest = plan(rounds: 3, work: false, round: 2);
      expect(fromRest.length, 3);
      expect(fromRest.first.title, 'Waktu istirahat selesai');
    },
  );

  test('Denied notification permission schedules nothing', () async {
    allowed = false;
    final notifications = PomodoroNotifications();
    expect(await notifications.prepare(), contains('tidak diizinkan'));
    expect(await notifications.replace(plan()), contains('tidak diizinkan'));
    expect(pending, isEmpty);
    expect(
      calls.any((c) => c.method == 'requestExactAlarmsPermission'),
      isFalse,
    );
  });

  test(
    'Uses alarm-clock alarms, cancels on pause and replaces dates on resume',
    () async {
      final notifications = PomodoroNotifications();
      expect(await notifications.prepare(), isNull);
      expect(await notifications.replace(plan()), isNull);
      expect(pending, {4100, 4101, 4102, 4103});
      final scheduled =
          calls.where((c) => c.method == 'zonedSchedule').first.arguments
              as Map;
      expect(
        (scheduled['platformSpecifics'] as Map)['scheduleMode'],
        'alarmClock',
      );
      await notifications.cancelPending();
      expect(pending, isEmpty);
      await notifications.replace(plan(rounds: 1, work: false));
      expect(pending, {4100});
    },
  );

  test('Without exact alarm permission, reports delayed reminders', () async {
    exact = false;
    final notifications = PomodoroNotifications();
    await notifications.prepare();
    expect(
      calls.any((c) => c.method == 'requestExactAlarmsPermission'),
      isTrue,
    );
    expect(await notifications.replace(plan()), contains('dapat terlambat'));
    final scheduled =
        calls.where((c) => c.method == 'zonedSchedule').first.arguments as Map;
    expect(
      (scheduled['platformSpecifics'] as Map)['scheduleMode'],
      'inexactAllowWhileIdle',
    );
  });

  test('Rapid pause cancels even when scheduling is still queued', () async {
    final notifications = PomodoroNotifications();
    final schedule = notifications.replace(plan());
    final pause = notifications.cancelPending();
    await Future.wait([schedule, pause]);
    expect(pending, isEmpty);
  });

  test(
    'Scheduling failure returns a warning and leaves no pending reminders',
    () async {
      failSchedule = true;
      final notifications = PomodoroNotifications();
      expect(
        await notifications.replace(plan()),
        contains('gagal dijadwalkan'),
      );
      expect(pending, isEmpty);
    },
  );
}
