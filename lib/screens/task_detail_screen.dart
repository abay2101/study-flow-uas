import 'package:flutter/material.dart';

import '../models/task.dart';
import '../services/task_service.dart';

class TaskDetailScreen extends StatefulWidget {
  final Task task;

  const TaskDetailScreen({super.key, required this.task});

  @override
  State<TaskDetailScreen> createState() => _TaskDetailScreenState();
}

class _TaskDetailScreenState extends State<TaskDetailScreen> {
  final TaskService _service = TaskService();

  late bool _isCompleted;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _isCompleted = widget.task.isCompleted;
  }

  String _formatDeadline(String? value) {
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

  Future<void> _saveStatus(bool value) async {
    if (value == _isCompleted || _isSaving) return;

    setState(() => _isSaving = true);

    final task = widget.task;

    final updatedTask = Task(
      id: task.id,
      title: task.title,
      course: task.course,
      description: task.description,
      deadline: task.deadline,
      isCompleted: value,
      createdAt: task.createdAt,
    );

    try {
      await _service.updateTask(updatedTask);

      if (!mounted) return;

      setState(() {
        _isCompleted = value;
        _isSaving = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Status tugas berhasil diperbarui.')),
      );
    } catch (_) {
      if (!mounted) return;

      setState(() => _isSaving = false);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal memperbarui status tugas.')),
      );
    }
  }

  Widget _detailRow(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
  }) {
    final colors = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: colors.primary),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: colors.onSurfaceVariant,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 4),
                Text(value, style: const TextStyle(fontSize: 15)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final task = widget.task;
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Detail Tugas')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: colors.primaryContainer,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.assignment_outlined,
                  size: 36,
                  color: colors.onPrimaryContainer,
                ),
                const SizedBox(height: 16),
                Text(
                  task.title,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colors.onPrimaryContainer,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  task.course.isEmpty ? 'Umum' : task.course,
                  style: TextStyle(color: colors.onPrimaryContainer),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Informasi tugas',
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          _detailRow(
            context,
            icon: Icons.menu_book_outlined,
            label: 'Mata kuliah',
            value: task.course.isEmpty ? 'Umum' : task.course,
          ),
          _detailRow(
            context,
            icon: Icons.calendar_today_outlined,
            label: 'Deadline',
            value: _formatDeadline(task.deadline),
          ),
          _detailRow(
            context,
            icon: Icons.notes_outlined,
            label: 'Deskripsi',
            value: task.description.trim().isEmpty
                ? 'Tidak ada deskripsi'
                : task.description,
          ),
          const SizedBox(height: 24),
          Text(
            'Status tugas',
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<bool>(
            initialValue: _isCompleted,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.check_circle_outline),
            ),
            items: const [
              DropdownMenuItem(value: false, child: Text('Belum selesai')),
              DropdownMenuItem(value: true, child: Text('Selesai')),
            ],
            onChanged: _isSaving
                ? null
                : (value) {
                    if (value != null) {
                      _saveStatus(value);
                    }
                  },
          ),
          if (_isSaving) ...[
            const SizedBox(height: 16),
            const Center(child: CircularProgressIndicator()),
          ],
        ],
      ),
    );
  }
}
