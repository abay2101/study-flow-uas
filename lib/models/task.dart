class Task {
  final int? id;
  final String title;
  final String course;
  final String description;
  final String? deadline;
  final bool isCompleted;
  final String createdAt;

  const Task({
    this.id,
    required this.title,
    this.course = '',
    this.description = '',
    this.deadline,
    this.isCompleted = false,
    required this.createdAt,
  });

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'title': title,
      'course': course,
      'description': description,
      'deadline': deadline,
      'is_completed': isCompleted ? 1 : 0,
      'created_at': createdAt,
    };
  }

  factory Task.fromMap(Map<String, Object?> map) {
    return Task(
      id: map['id'] as int,
      title: map['title'] as String,
      course: map['course'] as String,
      description: map['description'] as String,
      deadline: map['deadline'] as String?,
      isCompleted: map['is_completed'] == 1,
      createdAt: map['created_at'] as String,
    );
  }
}
