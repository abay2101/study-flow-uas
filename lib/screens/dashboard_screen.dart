import 'package:flutter/material.dart';

import '../models/task.dart';
import '../services/pomodoro_controller.dart';
import '../services/preferences_service.dart';
import '../services/task_service.dart';
import '../services/task_change_notifier.dart';
import 'task_detail_screen.dart';

class DashboardScreen extends StatefulWidget {
  final Future<void> Function() onSettings;
  final Future<void> Function() onPomodoro;
  final PomodoroController pomodoro;
  const DashboardScreen({
    super.key,
    required this.onAddTask,
    required this.onSettings,
    required this.onPomodoro,
    required this.pomodoro,
  });

  final Future<void> Function() onAddTask;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final TaskService _taskService = TaskService();
  final PreferencesService _preferences = PreferencesService();

  late Future<String> _userNameFuture;
  late Future<int> _activeCountFuture;
  late Future<List<Task>> _upcomingTasksFuture;
  Future<void> _handleSettings() async {
    await widget.onSettings();

    if (mounted) {
      setState(_loadDashboard);
    }
  }

  @override
  void initState() {
    super.initState();
    _loadDashboard();
    TaskChangeNotifier.revision.addListener(_onTasksChanged);
  }

  void _onTasksChanged() {
    if (!mounted) return;

    setState(_loadDashboard);
  }

  @override
  void dispose() {
    TaskChangeNotifier.revision.removeListener(_onTasksChanged);
    super.dispose();
  }

  void _loadDashboard() {
    _userNameFuture = _preferences.getUserName();
    _activeCountFuture = _taskService.getActiveTaskCount();
    _upcomingTasksFuture = _taskService.getUpcomingTasks();
  }

  Future<void> _refreshDashboard() async {
    setState(_loadDashboard);

    try {
      await Future.wait([
        _userNameFuture,
        _activeCountFuture,
        _upcomingTasksFuture,
      ]);
    } catch (_) {
      // FutureBuilder akan menampilkan pesan error.
    }
  }

  String _formatDate(String? value) {
    if (value == null || value.isEmpty) {
      return 'Tanpa deadline';
    }

    final date = DateTime.tryParse(value);
    if (date == null) return value;

    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];

    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  String _deadlineLabel(String? value) {
    if (value == null || value.isEmpty) {
      return 'Tanpa deadline';
    }

    final date = DateTime.tryParse(value);
    if (date == null) return 'Deadline tidak valid';

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final deadline = DateTime(date.year, date.month, date.day);
    final difference = deadline.difference(today).inDays;

    if (difference < 0) return 'Terlambat';
    if (difference == 0) return 'Hari ini';
    if (difference == 1) return 'Besok';

    return '$difference hari lagi';
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      floatingActionButton: FloatingActionButton(
        heroTag: null,
        onPressed: widget.onAddTask,
        tooltip: 'Tambah tugas',
        child: const Icon(Icons.add),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _refreshDashboard,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: colors.primary,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.school_rounded,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'StudyFlow',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'Kelola tugas, raih targetmu',
                          style: TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: _handleSettings,
                    icon: const Icon(Icons.settings_outlined),
                    tooltip: 'Pengaturan',
                  ),
                ],
              ),

              const SizedBox(height: 28),

              FutureBuilder<String>(
                future: _userNameFuture,
                builder: (context, snapshot) {
                  final name = snapshot.data ?? 'Abay';

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Halo, $name!',
                        style: const TextStyle(
                          fontSize: 25,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        'Mari selesaikan tugasmu satu per satu.',
                        style: TextStyle(color: colors.onSurfaceVariant),
                      ),
                    ],
                  );
                },
              ),

              const SizedBox(height: 18),

              Card(
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: widget.onPomodoro,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: colors.primaryContainer,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            Icons.timer_outlined,
                            color: colors.onPrimaryContainer,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Fokus · Pomodoro',
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 3),
                              ListenableBuilder(
                                listenable: widget.pomodoro,
                                builder: (context, _) =>
                                    ValueListenableBuilder<int>(
                                      valueListenable:
                                          widget.pomodoro.remaining,
                                      builder: (context, seconds, _) => Text(
                                        widget.pomodoro.isActive
                                            ? '${widget.pomodoro.activeStatus} · ${formatPomodoroTime(seconds)}'
                                            : 'Atur waktu fokus dan istirahat',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall
                                            ?.copyWith(
                                              color: colors.onSurfaceVariant,
                                            ),
                                      ),
                                    ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: colors.primary,
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 22),

              FutureBuilder<int>(
                future: _activeCountFuture,
                builder: (context, snapshot) {
                  final isLoading =
                      snapshot.connectionState == ConnectionState.waiting;
                  final hasError = snapshot.hasError;

                  return Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: colors.primary,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Tugas aktif',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                isLoading
                                    ? '...'
                                    : hasError
                                    ? '!'
                                    : '${snapshot.data ?? 0}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 38,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Tugas yang belum selesai',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.assignment_rounded,
                          color: Colors.white,
                          size: 58,
                        ),
                      ],
                    ),
                  );
                },
              ),

              const SizedBox(height: 28),

              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Deadline terdekat',
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
              ),

              const SizedBox(height: 8),

              FutureBuilder<List<Task>>(
                future: _upcomingTasksFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Padding(
                      padding: EdgeInsets.all(28),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }

                  if (snapshot.hasError) {
                    return _MessageCard(
                      icon: Icons.error_outline,
                      message: 'Gagal memuat deadline.',
                      actionLabel: 'Coba lagi',
                      onAction: _refreshDashboard,
                    );
                  }

                  final tasks = snapshot.data ?? [];

                  if (tasks.isEmpty) {
                    return _MessageCard(
                      icon: Icons.event_available_outlined,
                      message: 'Belum ada deadline mendatang.',
                      actionLabel: 'Tambah tugas',
                      onAction: widget.onAddTask,
                    );
                  }

                  return Column(
                    children: tasks.map((task) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _TaskDeadlineCard(
                          task: task,
                          dateLabel: _formatDate(task.deadline),
                          deadlineLabel: _deadlineLabel(task.deadline),
                          onTap: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => TaskDetailScreen(task: task),
                              ),
                            );
                          },
                        ),
                      );
                    }).toList(),
                  );
                },
              ),

              const SizedBox(height: 12),

              OutlinedButton.icon(
                onPressed: widget.onAddTask,
                icon: const Icon(Icons.add),
                label: const Text('Tambah tugas baru'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TaskDeadlineCard extends StatelessWidget {
  final Task task;
  final String dateLabel;
  final String deadlineLabel;
  final VoidCallback onTap;

  const _TaskDeadlineCard({
    required this.task,
    required this.dateLabel,
    required this.deadlineLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isOverdue = deadlineLabel == 'Terlambat';

    return Material(
      color: colors.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: colors.outlineVariant.withValues(alpha: 0.6),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: colors.primaryContainer,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  Icons.assignment_outlined,
                  color: colors.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      task.course.isEmpty ? 'Umum' : task.course,
                      style: TextStyle(
                        fontSize: 12,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(
                          Icons.calendar_today_outlined,
                          size: 13,
                          color: colors.onSurfaceVariant,
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            dateLabel,
                            style: TextStyle(
                              fontSize: 12,
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: isOverdue
                        ? colors.errorContainer
                        : colors.primaryContainer,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    deadlineLabel,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 10,
                      color: isOverdue
                          ? colors.onErrorContainer
                          : colors.onPrimaryContainer,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MessageCard extends StatelessWidget {
  final IconData icon;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  const _MessageCard({
    required this.icon,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        children: [
          Icon(icon, size: 38, color: colors.primary),
          const SizedBox(height: 10),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 10),
          TextButton(onPressed: onAction, child: Text(actionLabel)),
        ],
      ),
    );
  }
}
