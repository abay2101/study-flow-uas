import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../models/pomodoro_session.dart';
import 'pomodoro_service.dart';
import 'pomodoro_notifications.dart';

class PomodoroController extends ChangeNotifier with WidgetsBindingObserver {
  PomodoroController({
    PomodoroService? service,
    DateTime Function()? now,
    PomodoroNotifications? notifications,
  }) : _service = service ?? PomodoroService(),
       _notifications = notifications ?? PomodoroNotifications.instance,
       _now = now ?? DateTime.now {
    WidgetsBinding.instance.addObserver(this);
  }

  final PomodoroService _service;
  final PomodoroNotifications _notifications;
  String? notificationMessage;
  final DateTime Function() _now;
  final _remaining = ValueNotifier<int>(0);
  final _historyRevision = ValueNotifier<int>(0);
  ValueListenable<int> get remaining => _remaining;
  ValueListenable<int> get historyRevision => _historyRevision;

  Timer? _ticker;
  Timer? _notesDebounce;
  Future<void>? _initialization;
  DateTime? _deadline;
  Duration _pausedTime = Duration.zero;
  PomodoroSession? _session;
  String _notes = '';
  String? _finalStatus;
  int _currentRound = 1;
  int _phaseSeconds = 0;
  int _workDone = 0;
  int _restDone = 0;
  bool _isWork = true;
  bool _saving = false;
  bool _disposed = false;

  int? get sessionId => _session?.id;
  String get sessionName => _session?.name ?? '';
  String get notes => _notes;
  String? get finalStatus => _finalStatus;
  int get currentRound => _currentRound;
  int get phaseSeconds => _phaseSeconds;
  int get roundCount => _session?.roundCount ?? 0;
  bool get isActive => _session != null && _finalStatus == null;
  bool get isPaused => isActive && _deadline == null;
  bool get isWork => _isWork;
  bool get isSaving => _saving;
  String get activeStatus => isPaused ? 'Dijeda' : 'Berjalan';

  Future<void> _initialize() => _initialization ??= _closeAbandonedSessions();

  Future<List<PomodoroSession>> getHistory() async {
    await _initialize();
    return _service.getSessions();
  }

  Future<PomodoroSession?> getSession(int id) => _service.getSession(id);

  Future<void> _closeAbandonedSessions() async {
    try {
      await _service.markAbandonedSessionsInterrupted();
    } catch (_) {
      _initialization = null;
      rethrow;
    }
  }

  Future<void> start({
    required String name,
    required int workMinutes,
    required int restMinutes,
    required int additionalLoops,
    required String notes,
  }) async {
    if (_saving || isActive) return;
    _saving = true;
    notifyListeners();
    try {
      await _initialize();
      notificationMessage = await _notifications.prepare();
      if (_disposed) return;
      final now = _now();
      final session = PomodoroSession(
        name: name,
        workSeconds: workMinutes * 60,
        restSeconds: restMinutes * 60,
        roundCount: additionalLoops + 1,
        status: 'active',
        startedAt: now.toIso8601String(),
        notes: notes,
      );
      final id = await _service.startSession(session);
      if (_disposed) return;
      _session = PomodoroSession.fromMap(session.toMap()..['id'] = id);
      _notes = notes;
      _finalStatus = null;
      _workDone = 0;
      _restDone = 0;
      _currentRound = 1;
      _isWork = true;
      _phaseSeconds = session.workSeconds;
      _deadline = now.add(Duration(seconds: _phaseSeconds));
      _remaining.value = _phaseSeconds;
      _startTicker();
      _historyRevision.value++;
      await _scheduleNotifications();
    } finally {
      _saving = false;
      if (!_disposed) notifyListeners();
    }
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(
      const Duration(seconds: 1),
      (_) => unawaited(_tick()),
    );
  }

  Future<void> _scheduleNotifications() async {
    if (!isActive || _deadline == null) return;
    final message = await _notifications.replace(
      buildPomodoroReminders(
        name: sessionName,
        deadline: _deadline!,
        isWork: _isWork,
        currentRound: _currentRound,
        roundCount: roundCount,
        workSeconds: _session!.workSeconds,
        restSeconds: _session!.restSeconds,
      ),
    );
    notificationMessage = message;
    if (!_disposed) notifyListeners();
  }

  int _wholeSeconds(Duration duration) =>
      (duration.inMicroseconds / Duration.microsecondsPerSecond).ceil();

  Future<void> _tick() async {
    final currentDeadline = _deadline;
    if (_saving || currentDeadline == null) return;
    var deadline = currentDeadline;
    final now = _now();
    var changedPhase = false;
    while (!deadline.isAfter(now)) {
      if (!_isWork && _currentRound == roundCount) {
        await _finish('completed', deadline, _phaseSeconds);
        return;
      }
      if (_isWork) {
        _workDone += _phaseSeconds;
        _phaseSeconds = _session!.restSeconds;
      } else {
        _restDone += _phaseSeconds;
        _currentRound++;
        _phaseSeconds = _session!.workSeconds;
      }
      _isWork = !_isWork;
      deadline = deadline.add(Duration(seconds: _phaseSeconds));
      _deadline = deadline;
      changedPhase = true;
    }
    _remaining.value = _wholeSeconds(deadline.difference(now));
    if (changedPhase) {
      notifyListeners();
      unawaited(_saveProgress());
    }
  }

  void togglePause() {
    if (!isActive || _saving) return;
    if (isPaused) {
      _deadline = _now().add(_pausedTime);
      _startTicker();
      unawaited(_scheduleNotifications());
    } else {
      unawaited(_tick());
      if (!isActive || _saving) return;
      _pausedTime = _deadline!.difference(_now());
      if (_pausedTime <= Duration.zero) {
        unawaited(_tick());
        return;
      }
      _remaining.value = _wholeSeconds(_pausedTime);
      _deadline = null;
      _ticker?.cancel();
      unawaited(_notifications.cancelPending());
      unawaited(_saveProgress());
    }
    if (!_disposed) notifyListeners();
  }

  Future<void> stop() async {
    if (!isActive || _saving) return;
    await _tick();
    if (_disposed || !isActive || _saving) return;
    final now = _now();
    final left = _deadline?.difference(now) ?? _pausedTime;
    final elapsed = (_phaseSeconds - _wholeSeconds(left)).clamp(
      0,
      _phaseSeconds,
    );
    await _finish('interrupted', now, elapsed);
  }

  Future<void> _finish(String status, DateTime endedAt, int elapsed) async {
    _saving = true;
    notifyListeners();
    try {
      await _service.finishSession(
        id: sessionId!,
        status: status,
        endedAt: endedAt,
        completedWorkSeconds: _workDone + (_isWork ? elapsed : 0),
        completedRestSeconds: _restDone + (_isWork ? 0 : elapsed),
        notes: _notes,
      );
      if (_disposed) return;
      _ticker?.cancel();
      _notesDebounce?.cancel();
      _deadline = null;
      _finalStatus = status;
      // Let Android deliver the final reminder even if its alarm dispatch is
      // slightly later than this foreground tick.
      if (status != 'completed') await _notifications.cancelPending();
      _historyRevision.value++;
    } catch (error) {
      debugPrint('Gagal menyimpan hasil Pomodoro: $error');
      if (status == 'interrupted') rethrow;
    } finally {
      _saving = false;
      if (!_disposed) notifyListeners();
    }
  }

  void updateNotes(String value) {
    if (!isActive || _saving) return;
    _notes = value;
    _notesDebounce?.cancel();
    _notesDebounce = Timer(
      const Duration(milliseconds: 500),
      () => unawaited(_saveProgress()),
    );
  }

  Future<void> _saveProgress() async {
    try {
      await _service.saveProgress(
        id: sessionId!,
        completedWorkSeconds: _workDone,
        completedRestSeconds: _restDone,
        notes: _notes,
      );
    } catch (error) {
      debugPrint('Gagal menyimpan progres Pomodoro: $error');
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_tick());
  }

  @override
  void dispose() {
    _disposed = true;
    WidgetsBinding.instance.removeObserver(this);
    _ticker?.cancel();
    _notesDebounce?.cancel();
    unawaited(_notifications.cancelPending());
    _remaining.dispose();
    _historyRevision.dispose();
    super.dispose();
  }
}

String formatPomodoroTime(int seconds) {
  final hours = seconds ~/ 3600;
  final minutes = ((seconds % 3600) ~/ 60).toString().padLeft(2, '0');
  final remainder = (seconds % 60).toString().padLeft(2, '0');
  return hours > 0
      ? '${hours.toString().padLeft(2, '0')}:$minutes:$remainder'
      : '$minutes:$remainder';
}
