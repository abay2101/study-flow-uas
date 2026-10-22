import 'package:flutter/material.dart';

import '../models/task.dart';
import '../services/task_service.dart';
import '../services/task_change_notifier.dart';
import 'task_detail_screen.dart';

class TaskListScreen extends StatefulWidget {
  final bool completedOnly;
  final VoidCallback? onAddTask;

  const TaskListScreen({super.key, this.completedOnly = false, this.onAddTask});

  @override
  State<TaskListScreen> createState() => _TaskListScreenState();
}

class _TaskListScreenState extends State<TaskListScreen> {
  final TaskService _service = TaskService();
  final TextEditingController _searchController = TextEditingController();

  late Future<List<Task>> _tasksFuture;
  String _search = '';
  bool _selectionMode = false;
  final Set<int> _selectedIds = <int>{};
  bool _isDeleting = false;

  @override
  void initState() {
    super.initState();
    _loadTasks();
    TaskChangeNotifier.revision.addListener(_onTasksChanged);
  }

  Future<void> _openTaskDetail(Task task) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => TaskDetailScreen(task: task)),
    );

    if (mounted) {
      await _refreshTasks();
    }
  }

  void _onTasksChanged() {
    if (!mounted) return;

    setState(_loadTasks);
  }

  @override
  void dispose() {
    TaskChangeNotifier.revision.removeListener(_onTasksChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _loadTasks() {
    _tasksFuture = _service.getTasks();
  }

  Future<void> _refreshTasks() async {
    setState(_loadTasks);
    try {
      await _tasksFuture;
    } catch (_) {
      // Error ditampilkan oleh FutureBuilder.
    }
  }

  DateTime? _parseDeadline(String? value) {
    if (value == null || value.isEmpty) return null;
    return DateTime.tryParse(value);
  }

  bool _isOverdue(Task task) {
    if (task.isCompleted) return false;
    final date = _parseDeadline(task.deadline);
    if (date == null) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final deadline = DateTime(date.year, date.month, date.day);
    return deadline.isBefore(today);
  }

  String _formatDeadline(String? value) {
    final date = _parseDeadline(value);
    if (date == null) return 'Tanpa deadline';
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

  List<Task> _visibleTasks(List<Task> allTasks) {
    final query = _search.trim().toLowerCase();
    return allTasks.where((task) {
      final inThisPage = widget.completedOnly ? task.isCompleted : true;
      final matchesSearch =
          task.title.toLowerCase().contains(query) ||
          task.course.toLowerCase().contains(query);
      return inThisPage && matchesSearch;
    }).toList()..sort((a, b) {
      final aDate = _parseDeadline(a.deadline);
      final bDate = _parseDeadline(b.deadline);
      if (aDate == null && bDate == null) return 0;
      if (aDate == null) return 1;
      if (bDate == null) return -1;
      return aDate.compareTo(bDate);
    });
  }

  Future<void> _toggleTask(Task task) async {
    try {
      await _service.toggleTaskStatus(task);
      if (!mounted) return;
      await _refreshTasks();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal memperbarui status tugas.')),
      );
    }
  }

  void _toggleSelection(Task task, bool selected) {
    final id = task.id;
    if (id == null) return;
    setState(() {
      if (selected) {
        _selectedIds.add(id);
      } else {
        _selectedIds.remove(id);
      }
      if (_selectedIds.isEmpty) _selectionMode = false;
    });
  }

  void _selectAll(List<Task> tasks) {
    setState(() {
      _selectionMode = true;
      _selectedIds
        ..clear()
        ..addAll(
          tasks.where((task) => task.id != null).map((task) => task.id!),
        );
    });
  }

  void _cancelSelection() {
    setState(() {
      _selectionMode = false;
      _selectedIds.clear();
    });
  }

  Future<bool> _confirmDelete({
    required String title,
    required String message,
    required String confirmLabel,
  }) async {
    return await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text(title),
            content: Text(message),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Batal'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: Text(confirmLabel),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> _deleteOne(Task task) async {
    final confirmed = await _confirmDelete(
      title: 'Hapus tugas?',
      message: 'Tugas "${task.title}" akan dihapus permanen.',
      confirmLabel: 'Hapus',
    );
    if (!confirmed) return;

    try {
      await _service.deleteTask(task.id!);
      if (!mounted) return;
      await _refreshTasks();
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Tugas berhasil dihapus.')));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Gagal menghapus tugas.')));
    }
  }

  Future<void> _deleteSelected(List<Task> visibleTasks) async {
    final visibleIds = visibleTasks
        .where((task) => task.id != null && _selectedIds.contains(task.id))
        .map((task) => task.id!)
        .toSet();
    final ids = visibleIds.toList();
    if (ids.isEmpty) return;
    final confirmed = await _confirmDelete(
      title: 'Hapus ${ids.length} tugas?',
      message: 'Tugas yang dipilih akan dihapus permanen. Tindakan ini tidak dapat dibatalkan.',
      confirmLabel: 'Hapus pilihan',
    );
    if (!confirmed) return;

    setState(() => _isDeleting = true);
    try {
      for (final id in ids) {
        await _service.deleteTask(id);
      }
      if (!mounted) return;
      _cancelSelection();
      await _refreshTasks();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${ids.length} tugas berhasil dihapus.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Sebagian tugas mungkin belum terhapus. Coba muat ulang.',
          ),
        ),
      );
      await _refreshTasks();
    } finally {
      if (mounted) setState(() => _isDeleting = false);
    }
  }

  Future<void> _clearAll(List<Task> visibleTasks) async {
    final targets = widget.completedOnly
        ? visibleTasks.where((task) => task.isCompleted).toList()
        : visibleTasks;
    if (targets.isEmpty) return;

    final scope = widget.completedOnly
        ? 'Semua tugas yang selesai akan dihapus permanen. Tugas aktif tidak akan terhapus.'
        : 'Semua tugas, termasuk tugas aktif dan selesai, akan dihapus permanen.';
    final confirmed = await _confirmDelete(
      title: widget.completedOnly
          ? 'Bersihkan tugas selesai?'
          : 'Hapus semua tugas?',
      message: '$scope Tindakan ini tidak dapat dibatalkan.',
      confirmLabel: widget.completedOnly ? 'Bersihkan' : 'Hapus semua',
    );
    if (!confirmed) return;

    setState(() => _isDeleting = true);
    try {
      for (final task in targets) {
        if (task.id != null) await _service.deleteTask(task.id!);
      }
      if (!mounted) return;
      _cancelSelection();
      await _refreshTasks();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${targets.length} tugas berhasil dihapus.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal membersihkan tugas. Coba muat ulang.'),
        ),
      );
      await _refreshTasks();
    } finally {
      if (mounted) setState(() => _isDeleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final title = widget.completedOnly ? 'Tugas Selesai' : 'Semua Tugas';

    return Scaffold(
      floatingActionButton: widget.onAddTask == null || _selectionMode
          ? null
          : FloatingActionButton(
              onPressed: widget.onAddTask,
              tooltip: 'Tambah tugas',
              child: const Icon(Icons.add),
            ),
      body: SafeArea(
        child: FutureBuilder<List<Task>>(
          future: _tasksFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return _emptyState(
                icon: Icons.error_outline,
                title: 'Gagal memuat tugas',
                subtitle: 'Periksa penyimpanan aplikasi.',
                action: TextButton(
                  onPressed: _refreshTasks,
                  child: const Text('Coba lagi'),
                ),
              );
            }

            final allTasks = snapshot.data ?? <Task>[];
            final tasks = _visibleTasks(allTasks);
            final selectedVisible = tasks
                .where(
                  (task) => task.id != null && _selectedIds.contains(task.id),
                )
                .length;

            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              _selectionMode
                                  ? '$selectedVisible dipilih'
                                  : title,
                              style: Theme.of(context).textTheme.headlineSmall
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                          ),
                          if (_selectionMode)
                            IconButton(
                              tooltip: 'Batal memilih',
                              onPressed: _cancelSelection,
                              icon: const Icon(Icons.close),
                            )
                          else ...[
                            IconButton(
                              tooltip: 'Segarkan daftar',
                              onPressed: _refreshTasks,
                              icon: const Icon(Icons.refresh),
                            ),
                            PopupMenuButton<String>(
                              tooltip: 'Opsi pengelolaan',
                              onSelected: (value) {
                                if (value == 'select') {
                                  setState(() => _selectionMode = true);
                                } else if (value == 'clear') {
                                  _clearAll(allTasks);
                                }
                              },
                              itemBuilder: (_) => [
                                const PopupMenuItem(
                                  value: 'select',
                                  child: Text('Pilih beberapa tugas'),
                                ),
                                PopupMenuItem(
                                  value: 'clear',
                                  child: Text(
                                    widget.completedOnly
                                        ? 'Bersihkan semua yang selesai'
                                        : 'Hapus semua tugas',
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),

                      const SizedBox(height: 6),
                      Text(
                        widget.completedOnly
                            ? 'Cari dan bersihkan tugas yang telah selesai.'
                            : 'Cari, kelola, dan pantau tugas kuliahmu.',
                        style: TextStyle(color: colors.onSurfaceVariant),
                      ),
                      const SizedBox(height: 18),
                      TextField(
                        controller: _searchController,
                        onChanged: (value) => setState(() => _search = value),
                        decoration: InputDecoration(
                          hintText: 'Cari judul atau mata kuliah...',
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: _search.isEmpty
                              ? null
                              : IconButton(
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() => _search = '');
                                  },
                                  icon: const Icon(Icons.close),
                                ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                      if (_selectionMode) ...[
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            OutlinedButton.icon(
                              onPressed: tasks.isEmpty
                                  ? null
                                  : () => _selectAll(tasks),
                              icon: const Icon(Icons.select_all),
                              label: const Text('Pilih semua hasil'),
                            ),
                            FilledButton.icon(
                              onPressed: selectedVisible == 0 || _isDeleting
                                  ? null
                                  : () => _deleteSelected(tasks),
                              icon: const Icon(Icons.delete_outline),
                              label: Text('Hapus pilihan ($selectedVisible)'),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                Expanded(
                  child: tasks.isEmpty
                      ? _emptyState(
                          icon: Icons.inbox_outlined,
                          title: widget.completedOnly
                              ? 'Belum ada tugas selesai'
                              : 'Tidak ada tugas',
                          subtitle: _search.isNotEmpty
                              ? 'Coba kata kunci pencarian lain.'
                              : widget.completedOnly
                              ? 'Tugas yang kamu tandai selesai akan muncul di sini.'
                              : 'Tambahkan tugas kuliahmu untuk mulai mengaturnya.',
                          action: widget.onAddTask == null
                              ? null
                              : TextButton.icon(
                                  onPressed: widget.onAddTask,
                                  icon: const Icon(Icons.add),
                                  label: const Text('Tambah tugas'),
                                ),
                        )
                      : RefreshIndicator(
                          onRefresh: _refreshTasks,
                          child: ListView.builder(
                            padding: const EdgeInsets.fromLTRB(20, 4, 20, 100),
                            itemCount: tasks.length,
                            itemBuilder: (context, index) {
                              final task = tasks[index];
                              final selected =
                                  task.id != null &&
                                  _selectedIds.contains(task.id);
                              return _TaskListCard(
                                task: task,
                                deadlineText: _formatDeadline(task.deadline),
                                overdue: _isOverdue(task),
                                selectionMode: _selectionMode,
                                selected: selected,
                                onSelect: (value) =>
                                    _toggleSelection(task, value),
                                onToggle: () => _toggleTask(task),
                                onDelete: () => _deleteOne(task),
                                onTap: _selectionMode
                                    ? null
                                    : () => _openTaskDetail(task),
                              );
                            },
                          ),
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _emptyState({
    required IconData icon,
    required String title,
    required String subtitle,
    Widget? action,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 52, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 14),
            Text(
              title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(subtitle, textAlign: TextAlign.center),
            if (action != null) ...[const SizedBox(height: 12), action],
          ],
        ),
      ),
    );
  }
}


class _TaskListCard extends StatelessWidget {
  final Task task;
  final String deadlineText;
  final bool overdue;
  final bool selectionMode;
  final bool selected;
  final ValueChanged<bool> onSelect;
  final VoidCallback onToggle;
  final VoidCallback onDelete;
  final VoidCallback? onTap;

  const _TaskListCard({
    required this.task,
    required this.deadlineText,
    required this.overdue,
    required this.selectionMode,
    required this.selected,
    required this.onSelect,
    required this.onToggle,
    required this.onDelete,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      color: selected ? colors.primaryContainer : colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              if (selectionMode)
                Checkbox(
                  value: selected,
                  onChanged: (value) => onSelect(value ?? false),
                )
              else
                Checkbox(
                  value: task.isCompleted,
                  onChanged: (_) => onToggle(),
                ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.title,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        decoration: task.isCompleted
                            ? TextDecoration.lineThrough
                            : null,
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
                          task.isCompleted
                              ? Icons.check_circle_outline
                              : Icons.calendar_today_outlined,
                          size: 14,
                          color: overdue ? colors.error : colors.primary,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            task.isCompleted
                                ? 'Selesai • $deadlineText'
                                : deadlineText,
                            style: TextStyle(
                              fontSize: 12,
                              color: overdue ? colors.error : colors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (!selectionMode)
                IconButton(
                  tooltip: 'Hapus tugas',
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
