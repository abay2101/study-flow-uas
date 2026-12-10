import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/pomodoro_session.dart';
import '../services/pomodoro_controller.dart';

class PomodoroHistoryScreen extends StatefulWidget {
  const PomodoroHistoryScreen({super.key, required this.controller});

  final PomodoroController controller;

  @override
  State<PomodoroHistoryScreen> createState() => _PomodoroHistoryScreenState();
}

class _PomodoroHistoryScreenState extends State<PomodoroHistoryScreen> {
  late Future<List<PomodoroSession>> _sessionsFuture;

  @override
  void initState() {
    super.initState();
    _sessionsFuture = _loadSessions();
    widget.controller.historyRevision.addListener(_reload);
  }

  @override
  void dispose() {
    widget.controller.historyRevision.removeListener(_reload);
    super.dispose();
  }

  void _reload() {
    final future = _loadSessions();
    setState(() {
      _sessionsFuture = future;
    });
  }

  Future<List<PomodoroSession>> _loadSessions() =>
      widget.controller.getHistory();

  Future<void> _refresh() async {
    final future = _loadSessions();
    setState(() {
      _sessionsFuture = future;
    });
    await future;
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Riwayat sesi')),
      body: FutureBuilder<List<PomodoroSession>>(
        future: _sessionsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return _HistoryMessage(
              icon: Icons.error_outline,
              message: 'Riwayat sesi gagal dimuat.',
              actionLabel: 'Coba lagi',
              onAction: _refresh,
            );
          }
          final sessions = snapshot.data ?? const <PomodoroSession>[];
          if (sessions.isEmpty) {
            return _HistoryMessage(
              icon: Icons.hourglass_empty_rounded,
              message: 'Belum ada sesi fokus yang tersimpan.',
              actionLabel: 'Kembali',
              onAction: () => Navigator.pop(context),
            );
          }

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
              itemCount: sessions.length,
              itemBuilder: (context, index) {
                final session = sessions[index];
                final date = DateTime.tryParse(session.startedAt)?.toLocal();
                final previousDate = index == 0
                    ? null
                    : DateTime.tryParse(sessions[index - 1].startedAt)
                          ?.toLocal();
                final showDate =
                    index == 0 ||
                    date == null ||
                    previousDate == null ||
                    date.year != previousDate.year ||
                    date.month != previousDate.month ||
                    date.day != previousDate.day;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (showDate && date != null) ...[
                      if (index > 0) const SizedBox(height: 12),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8, top: 8),
                        child: Text(
                          _formatDate(date).toUpperCase(),
                          style: Theme.of(context).textTheme.labelMedium
                              ?.copyWith(
                                color: colors.onSurfaceVariant,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.5,
                              ),
                        ),
                      ),
                    ],
                    Card(
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () {
                          Navigator.push<void>(
                            context,
                            MaterialPageRoute(
                              builder: (_) => PomodoroDetailScreen(
                                sessionId: session.id!,
                                controller: widget.controller,
                              ),
                            ),
                          );
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      session.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  _StatusChip(
                                    session: session,
                                    controller: widget.controller,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Work ${_formatDuration(session.completedWorkSeconds)}'
                                '${session.roundCount == 0 ? ' · Tanpa istirahat' : ' · ${session.roundCount} putaran'}',
                                style: TextStyle(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      date == null
                                          ? 'Waktu tidak diketahui'
                                          : _formatTime(date),
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                            color: colors.onSurfaceVariant,
                                          ),
                                    ),
                                  ),
                                  Text(
                                    'Detail  ›',
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelLarge
                                        ?.copyWith(color: colors.primary),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class PomodoroDetailScreen extends StatefulWidget {
  final int sessionId;

  final PomodoroController controller;

  const PomodoroDetailScreen({
    super.key,
    required this.sessionId,
    required this.controller,
  });

  @override
  State<PomodoroDetailScreen> createState() => _PomodoroDetailScreenState();
}

class _PomodoroDetailScreenState extends State<PomodoroDetailScreen> {
  late Future<PomodoroSession?> _sessionFuture;

  @override
  void initState() {
    super.initState();
    _sessionFuture = widget.controller.getSession(widget.sessionId);
    widget.controller.historyRevision.addListener(_reload);
  }

  @override
  void dispose() {
    widget.controller.historyRevision.removeListener(_reload);
    super.dispose();
  }

  void _reload() {
    final future = widget.controller.getSession(widget.sessionId);
    setState(() {
      _sessionFuture = future;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Detail riwayat')),
      body: FutureBuilder<PomodoroSession?>(
        future: _sessionFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError || snapshot.data == null) {
            return const _HistoryMessage(
              icon: Icons.error_outline,
              message: 'Detail sesi tidak dapat dimuat.',
            );
          }
          final session = snapshot.data!;
          final startedAt = DateTime.tryParse(session.startedAt)?.toLocal();
          final endedAt = session.endedAt == null
              ? null
              : DateTime.tryParse(session.endedAt!)?.toLocal();
          final colors = Theme.of(context).colorScheme;
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            children: [
              Text(
                session.name,
                style: Theme.of(context).textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: _StatusChip(
                  session: session,
                  controller: widget.controller,
                  large: true,
                ),
              ),
              const SizedBox(height: 18),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      _DetailRow(
                        label: 'Tanggal',
                        value: startedAt == null
                            ? 'Tidak diketahui'
                            : _formatDate(startedAt),
                      ),
                      const Divider(height: 20),
                      _DetailRow(
                        label: 'Mulai',
                        value: startedAt == null ? '—' : _formatTime(startedAt),
                      ),
                      const Divider(height: 20),
                      _DetailRow(
                        label: 'Selesai',
                        value: endedAt == null ? '—' : _formatTime(endedAt),
                      ),
                      const Divider(height: 20),
                      _DetailRow(
                        label: 'Work selesai',
                        value: _formatDuration(session.completedWorkSeconds),
                      ),
                      const Divider(height: 20),
                      _DetailRow(
                        label: 'Rest selesai',
                        value: _formatDuration(session.completedRestSeconds),
                      ),
                      const Divider(height: 20),
                      _DetailRow(
                        label: 'Pengaturan',
                        value:
                            '${_formatDuration(session.workSeconds)} work · '
                            '${_formatDuration(session.restSeconds)} rest',
                      ),
                      const Divider(height: 20),
                      _DetailRow(
                        label: 'Putaran',
                        value: session.roundCount == 0
                            ? 'Tanpa istirahat'
                            : '${session.roundCount} putaran',
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Catatan sesi',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        session.notes.trim().isEmpty
                            ? 'Tidak ada catatan untuk sesi ini.'
                            : session.notes,
                        style: TextStyle(color: colors.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      children: [
        Expanded(
          child: Text(label, style: TextStyle(color: colors.onSurfaceVariant)),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}

class _StatusChip extends StatelessWidget {
  final PomodoroSession session;
  final PomodoroController controller;
  final bool large;

  const _StatusChip({
    required this.session,
    required this.controller,
    this.large = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    if (session.status == 'active') {
      return ListenableBuilder(
        listenable: controller,
        builder: (context, _) => _buildChip(
          context,
          controller.isActive && controller.sessionId == session.id
              ? controller.activeStatus
              : 'Aktif',
          controller.isPaused ? Icons.pause_rounded : Icons.timer_outlined,
          colors.onPrimaryContainer,
          colors.primaryContainer,
        ),
      );
    }
    final completed = session.status == 'completed';
    return _buildChip(
      context,
      completed ? 'Selesai' : 'Terhenti',
      completed ? Icons.check_rounded : Icons.stop_rounded,
      completed ? colors.onTertiaryContainer : colors.onErrorContainer,
      completed ? colors.tertiaryContainer : colors.errorContainer,
    );
  }

  Widget _buildChip(
    BuildContext context,
    String label,
    IconData icon,
    Color color,
    Color background,
  ) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: large ? 12 : 9,
        vertical: large ? 7 : 5,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: large ? 17 : 14, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(color: color, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class _HistoryMessage extends StatelessWidget {
  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _HistoryMessage({
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: colors.primary),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 12),
              TextButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}

String _formatDate(DateTime value) {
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
  return '${value.day} ${months[value.month - 1]} ${value.year}';
}

String _formatTime(DateTime value) =>
    '${value.hour.toString().padLeft(2, '0')}:'
    '${value.minute.toString().padLeft(2, '0')}';

String _formatDuration(int seconds) {
  final safe = math.max(0, seconds).toInt();
  final hours = safe ~/ 3600;
  final minutes = (safe % 3600) ~/ 60;
  final remainder = safe % 60;
  if (hours > 0) return '$hours jam $minutes menit';
  if (minutes > 0) return '$minutes menit';
  return '$remainder detik';
}
