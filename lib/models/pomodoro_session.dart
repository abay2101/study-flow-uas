class PomodoroSession {
  final int? id;
  final String name;
  final int workSeconds;
  final int restSeconds;
  // Older work-only sessions stored zero.
  final int roundCount;
  final String status;
  final String startedAt;
  final String? endedAt;
  final String notes;
  final int completedWorkSeconds;
  final int completedRestSeconds;

  const PomodoroSession({
    this.id,
    required this.name,
    required this.workSeconds,
    required this.restSeconds,
    required this.roundCount,
    required this.status,
    required this.startedAt,
    this.endedAt,
    this.notes = '',
    this.completedWorkSeconds = 0,
    this.completedRestSeconds = 0,
  });

  Map<String, Object?> toMap() => {
    'id': id,
    'name': name,
    'work_seconds': workSeconds,
    'rest_seconds': restSeconds,
    'loop_count': roundCount,
    'status': status,
    'started_at': startedAt,
    'ended_at': endedAt,
    'notes': notes,
    'completed_work_seconds': completedWorkSeconds,
    'completed_rest_seconds': completedRestSeconds,
  };

  factory PomodoroSession.fromMap(Map<String, Object?> map) => PomodoroSession(
    id: map['id'] as int,
    name: map['name'] as String,
    workSeconds: map['work_seconds'] as int,
    restSeconds: map['rest_seconds'] as int,
    roundCount: map['loop_count'] as int,
    status: map['status'] as String,
    startedAt: map['started_at'] as String,
    endedAt: map['ended_at'] as String?,
    notes: map['notes'] as String? ?? '',
    completedWorkSeconds: map['completed_work_seconds'] as int? ?? 0,
    completedRestSeconds: map['completed_rest_seconds'] as int? ?? 0,
  );
}
