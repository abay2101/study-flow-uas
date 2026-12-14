import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_flow/models/pomodoro_session.dart';
import 'package:study_flow/screens/pomodoro_screen.dart';
import 'package:study_flow/services/pomodoro_controller.dart';
import 'package:study_flow/services/pomodoro_service.dart';
import 'package:study_flow/services/pomodoro_notifications.dart';

void main() {
  testWidgets(
    'Denied reminders keep the timer usable and stop cancels alarms',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final reminders = _ReminderStore()
        ..message =
            'Notifikasi tidak diizinkan. Timer tetap berjalan tanpa pengingat.';
      final controller = PomodoroController(
        service: _SessionStore(),
        notifications: reminders,
      );
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(home: PomodoroScreen(controller: controller)),
      );
      await tester.pumpAndSettle();
      await controller.start(
        name: 'Belajar',
        workMinutes: 1,
        restMinutes: 1,
        additionalLoops: 0,
        notes: '',
      );
      await tester.pumpAndSettle();
      expect(controller.isActive, isTrue);
      expect(find.text(reminders.message!), findsOneWidget);
      await controller.stop();
      await tester.pumpAndSettle();
      expect(controller.finalStatus, 'interrupted');
      expect(reminders.cancellations, 1);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
  testWidgets('Both minute wheels raise the selected number after scrolling', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final controller = PomodoroController(
      service: _SessionStore(),
      notifications: _ReminderStore(),
    );
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(home: PomodoroScreen(controller: controller)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Loop sesi'), findsOneWidget);

    final wheels = find.byType(ListWheelScrollView);
    for (var index = 0; index < 2; index++) {
      final wheel = wheels.at(index);
      final scroll =
          tester.widget<ListWheelScrollView>(wheel).controller!
              as FixedExtentScrollController;
      final next = scroll.selectedItem + 1;
      final scrollAnimation = scroll.animateToItem(
        next,
        duration: const Duration(milliseconds: 200),
        curve: Curves.linear,
      );
      await tester.pumpAndSettle();
      await scrollAnimation;

      final selected = find.descendant(
        of: wheel,
        matching: find.text(next.toString().padLeft(2, '0')),
      );
      expect(tester.widget<Text>(selected).style?.fontWeight, FontWeight.bold);
      expect(
        tester.getCenter(selected).dy,
        closeTo(tester.getCenter(wheel).dy - 4, 0.1),
      );
    }

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('pomodoro_work_minutes'), 26);
    expect(prefs.getInt('pomodoro_rest_minutes'), 6);
  });

  for (final additionalLoops in [0, 1, 2]) {
    testWidgets('Pomodoro completes ${additionalLoops + 1} Work–Rest rounds', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      SharedPreferences.setMockInitialValues({
        'pomodoro_work_minutes': 1,
        'pomodoro_rest_minutes': 1,
        if (additionalLoops > 0) 'pomodoro_loop_count': additionalLoops,
      });
      var now = DateTime(2026);
      final service = _SessionStore();
      final reminders = _ReminderStore();
      final controller = PomodoroController(
        service: service,
        now: () => now,
        notifications: reminders,
      );
      addTearDown(controller.dispose);
      final rounds = additionalLoops + 1;

      await tester.pumpWidget(
        MaterialApp(home: PomodoroScreen(controller: controller)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Total: $rounds putaran'), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, 'Belajar');
      await tester.pumpAndSettle();
      final start = find.text('Mulai fokus');
      await tester.scrollUntilVisible(
        start.hitTestable(),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(start);
      await tester.pumpAndSettle();

      Future<void> finishPhase() async {
        now = now.add(const Duration(minutes: 1));
        await tester.pump(const Duration(seconds: 1));
        await tester.pumpAndSettle();
      }

      for (var round = 1; round <= rounds; round++) {
        expect(controller.isActive, isTrue);
        expect(find.text('Putaran $round dari $rounds'), findsOneWidget);
        expect(find.text('WORK'), findsOneWidget);
        await finishPhase();
        expect(controller.isActive, isTrue);
        expect(find.text('Putaran $round dari $rounds'), findsOneWidget);
        expect(find.text('REST'), findsOneWidget);
        expect(
          find.text(
            round == rounds
                ? 'Sesi akan selesai setelah istirahat.'
                : 'Work berikutnya akan dimulai otomatis.',
          ),
          findsOneWidget,
        );
        await finishPhase();
      }

      expect(controller.isActive, isFalse);
      expect(reminders.plans.single.length, rounds * 2);
      expect(
        reminders.cancellations,
        0,
      ); // Do not erase the final Android alarm.
      expect(service.session?.roundCount, rounds);
      expect(service.session?.completedWorkSeconds, rounds * 60);
      expect(service.session?.completedRestSeconds, rounds * 60);
      await tester.tap(find.text('Lihat riwayat'));
      await tester.pumpAndSettle();
      expect(find.text('Selesai'), findsOneWidget);
      expect(find.text('Work $rounds menit · $rounds putaran'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('Pomodoro survives leaving Fokus and opening Riwayat', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var now = DateTime(2026);
    final service = _SessionStore();
    final reminders = _ReminderStore();
    final controller = PomodoroController(
      service: service,
      now: () => now,
      notifications: reminders,
    );
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.push<void>(
                context,
                MaterialPageRoute(
                  builder: (_) => PomodoroScreen(controller: controller),
                ),
              ),
              child: const Text('Buka Fokus'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Buka Fokus'));
    await tester.pumpAndSettle();
    expect(find.text('Waktu kerja'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await controller.start(
      name: 'Belajar',
      workMinutes: 1,
      restMinutes: 1,
      additionalLoops: 0,
      notes: '',
    );
    await tester.pumpAndSettle();
    now = now.add(const Duration(seconds: 10));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('00:50'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(controller.isActive, isTrue);
    expect(service.session?.status, 'active');
    now = now.add(const Duration(seconds: 5));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('Buka Fokus'));
    await tester.pumpAndSettle();
    expect(find.text('00:45'), findsOneWidget);
    await tester.tap(find.byTooltip('Riwayat sesi'));
    await tester.pumpAndSettle();
    expect(find.text('Berjalan'), findsOneWidget);
    expect(service.cleanups, 1);

    controller.togglePause();
    await tester.pumpAndSettle();
    expect(find.text('Dijeda'), findsOneWidget);
    now = now.add(const Duration(minutes: 2));
    await tester.pump(const Duration(seconds: 2));
    expect(controller.remaining.value, 45);
    expect(reminders.cancellations, 1);

    controller.togglePause();
    expect(reminders.plans.length, 2);
    expect(reminders.plans.last.first.at, now.add(const Duration(seconds: 45)));
    now = now.add(const Duration(minutes: 2));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('Selesai'), findsOneWidget);
    expect(service.session?.completedWorkSeconds, 60);
    expect(service.session?.completedRestSeconds, 60);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}

class _ReminderStore extends PomodoroNotifications {
  String? message;
  final plans = <List<PomodoroReminder>>[];
  int cancellations = 0;
  @override
  Future<String?> prepare() async => message;
  @override
  Future<String?> replace(List<PomodoroReminder> reminders) async {
    plans.add(reminders);
    return message;
  }

  @override
  Future<void> cancelPending() async {
    cancellations++;
  }
}

class _SessionStore extends PomodoroService {
  PomodoroSession? session;
  int cleanups = 0;

  @override
  Future<void> markAbandonedSessionsInterrupted() async => cleanups++;

  @override
  Future<int> startSession(PomodoroSession value) async {
    session = PomodoroSession.fromMap(value.toMap()..['id'] = 1);
    return 1;
  }

  @override
  Future<List<PomodoroSession>> getSessions() async => [session!];

  @override
  Future<void> saveProgress({
    required int id,
    required int completedWorkSeconds,
    required int completedRestSeconds,
    String? notes,
  }) async {}

  @override
  Future<void> finishSession({
    required int id,
    required String status,
    required DateTime endedAt,
    required int completedWorkSeconds,
    required int completedRestSeconds,
    required String notes,
  }) async {
    session = PomodoroSession.fromMap({
      ...session!.toMap(),
      'status': status,
      'ended_at': endedAt.toIso8601String(),
      'completed_work_seconds': completedWorkSeconds,
      'completed_rest_seconds': completedRestSeconds,
      'notes': notes,
    });
  }
}
