import 'dart:async';

import 'package:flutter/material.dart';

import '../services/pomodoro_controller.dart';
import '../services/preferences_service.dart';
import 'pomodoro_history_screen.dart';

class PomodoroScreen extends StatefulWidget {
  const PomodoroScreen({super.key, required this.controller});

  final PomodoroController controller;

  @override
  State<PomodoroScreen> createState() => _PomodoroScreenState();
}

class _PomodoroScreenState extends State<PomodoroScreen> {
  final PreferencesService _preferences = PreferencesService();
  PomodoroController get _session => widget.controller;
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();

  int _workMinutes = 25;
  int _restMinutes = 5;
  int _additionalLoops = 0;
  bool _isLoading = true;
  bool _showResult = false;

  bool get _isRunning => _session.isActive;
  bool get _isSaving => _session.isSaving;
  bool get _isPaused => _session.isPaused;
  String? get _finalStatus => _showResult ? _session.finalStatus : null;

  static const int _maximumDurationMinutes = 60;

  @override
  void initState() {
    super.initState();
    if (_isRunning) {
      _nameController.text = _session.sessionName;
      _notesController.text = _session.notes;
      _showResult = true;
    }
    _session.addListener(_onSessionChanged);
    _loadSettings();
    _notesController.addListener(_onNotesChanged);
  }

  Future<void> _loadSettings() async {
    try {
      final values = await Future.wait([
        _preferences.getPomodoroWorkMinutes(),
        _preferences.getPomodoroRestMinutes(),
        _preferences.getPomodoroLoopCount(),
      ]);
      if (!mounted) return;
      setState(() {
        _workMinutes = values[0].clamp(0, _maximumDurationMinutes).toInt();
        _restMinutes = values[1].clamp(0, _maximumDurationMinutes).toInt();
        _additionalLoops = values[2].clamp(0, 10).toInt();
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showMessage('Gagal memuat pengaturan timer: $error');
    }
  }

  void _saveSettings() {
    unawaited(_preferences.savePomodoroWorkMinutes(_workMinutes));
    unawaited(_preferences.savePomodoroRestMinutes(_restMinutes));
    unawaited(_preferences.savePomodoroLoopCount(_additionalLoops));
  }

  void _setWorkMinutes(int value) {
    if (_workMinutes == value) return;
    setState(() => _workMinutes = value);
    unawaited(_preferences.savePomodoroWorkMinutes(value));
  }

  void _setRestMinutes(int value) {
    if (_restMinutes == value) return;
    setState(() => _restMinutes = value);
    unawaited(_preferences.savePomodoroRestMinutes(value));
  }

  void _onSessionChanged() {
    if (_isRunning) _showResult = true;
    setState(() {});
  }

  void _onNotesChanged() {
    _session.updateNotes(_notesController.text);
  }

  void _changeLoopCount(int value) {
    setState(() => _additionalLoops = value.clamp(0, 10).toInt());
    unawaited(_preferences.savePomodoroLoopCount(_additionalLoops));
  }

  Future<void> _startSession() async {
    if (_isSaving) return;
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      _showMessage('Beri nama untuk sesi fokusmu.');
      return;
    }
    if (_workMinutes <= 0 || _restMinutes <= 0) {
      _showMessage('Waktu kerja dan istirahat masing-masing minimal 1 menit.');
      return;
    }

    try {
      _saveSettings();
      await _session.start(
        name: name,
        workMinutes: _workMinutes,
        restMinutes: _restMinutes,
        additionalLoops: _additionalLoops,
        notes: _notesController.text,
      );
    } catch (error) {
      if (mounted) _showMessage('Gagal memulai sesi: $error');
    }
  }

  Future<void> _confirmStop() async {
    final shouldStop = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hentikan sesi?'),
        content: const Text(
          'Sesi akan tersimpan di riwayat dengan status Terhenti.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Lanjut fokus'),
          ),
          FilledButton.tonal(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hentikan'),
          ),
        ],
      ),
    );
    if (shouldStop == true && mounted) {
      try {
        await _session.stop();
      } catch (error) {
        if (mounted) _showMessage('Gagal menyimpan sesi: $error');
      }
    }
  }

  void _openHistory() {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => PomodoroHistoryScreen(controller: _session),
      ),
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  void dispose() {
    _session.removeListener(_onSessionChanged);
    _notesController.removeListener(_onNotesChanged);
    _nameController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isShowingTimer = _isRunning || _finalStatus != null;
    return Scaffold(
      appBar: isShowingTimer
          ? AppBar(
              title: const Text('Pomodoro'),
              actions: [
                IconButton(
                  onPressed: _openHistory,
                  tooltip: 'Riwayat sesi',
                  icon: const Icon(Icons.history_rounded),
                ),
              ],
            )
          : null,
      body: _isLoading && !isShowingTimer
          ? const SafeArea(child: Center(child: CircularProgressIndicator()))
          : _isRunning
          ? _buildTimer(colors)
          : _finalStatus != null
          ? _buildFinished(colors)
          : SafeArea(child: _buildSetup(colors)),
    );
  }

  Widget _buildSetup(ColorScheme colors) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? colors.surface : Colors.white;
    final borderColor = isDark
        ? colors.outlineVariant
        : const Color(0xFFE5EAF2);
    final titleColor = isDark ? colors.onSurface : const Color(0xFF172033);
    final secondaryColor = isDark
        ? colors.onSurfaceVariant
        : const Color(0xFF717B8C);

    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Pomodoro',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: titleColor,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            TextButton(
              onPressed: _openHistory,
              style: TextButton.styleFrom(
                foregroundColor: colors.primary,
                padding: EdgeInsets.zero,
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Riwayat'),
                  SizedBox(width: 2),
                  Icon(Icons.chevron_right_rounded, size: 18),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Ruang fokus untuk belajar',
          style: TextStyle(fontSize: 13, color: secondaryColor),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.fromLTRB(14, 9, 14, 10),
          decoration: BoxDecoration(
            color: cardColor,
            border: Border.all(color: borderColor),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'NAMA SESI',
                style: TextStyle(
                  color: secondaryColor,
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 6),
              SizedBox(
                height: 56,
                child: TextField(
                  controller: _nameController,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 16,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(4),
                      borderSide: const BorderSide(color: Color(0xFF79747E)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(4),
                      borderSide: const BorderSide(color: Color(0xFF79747E)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(4),
                      borderSide: BorderSide(color: colors.primary, width: 2),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 11),
        _buildDurationSettingsCard(
          colors: colors,
          cardColor: cardColor,
          borderColor: borderColor,
          titleColor: titleColor,
          secondaryColor: secondaryColor,
        ),
        const SizedBox(height: 11),
        _buildNotesField(colors, setup: true),
        const SizedBox(height: 11),
        SizedBox(
          height: 52,
          child: FilledButton(
            onPressed: _isSaving ? null : _startSession,
            style: FilledButton.styleFrom(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
            ),
            child: _isSaving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text(
                    'Mulai fokus',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildDurationSettingsCard({
    required ColorScheme colors,
    required Color cardColor,
    required Color borderColor,
    required Color titleColor,
    required Color secondaryColor,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      constraints: const BoxConstraints(minHeight: 370),
      padding: const EdgeInsets.fromLTRB(12, 28, 12, 24),
      decoration: BoxDecoration(
        color: cardColor,
        border: Border.all(color: borderColor),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Waktu kerja',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: titleColor,
                    fontSize: 20,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  'Waktu istirahat',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: titleColor,
                    fontSize: 20,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: Column(
                  children: [
                    _LoopingNumberPicker(
                      value: _workMinutes,
                      max: _maximumDurationMinutes,
                      onChanged: _setWorkMinutes,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'menit',
                      style: TextStyle(fontSize: 16, color: secondaryColor),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  children: [
                    _LoopingNumberPicker(
                      value: _restMinutes,
                      max: _maximumDurationMinutes,
                      onChanged: _setRestMinutes,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'menit',
                      style: TextStyle(fontSize: 16, color: secondaryColor),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 30),
          Divider(height: 4, thickness: 2, color: borderColor),
          const SizedBox(height: 7),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Loop sesi',
                      style: TextStyle(fontSize: 18, color: titleColor),
                    ),
                    Text(
                      'Total: ${_additionalLoops + 1} putaran',
                      style: TextStyle(color: colors.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              _buildLoopStepper(colors, isDark: isDark),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLoopStepper(ColorScheme colors, {required bool isDark}) {
    final pillColor = isDark
        ? colors.primaryContainer
        : const Color(0xFFEAF0FF);
    final textColor = isDark ? colors.onPrimaryContainer : colors.primary;
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 7),
      decoration: BoxDecoration(
        color: pillColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _LoopStepperAction(
            label: 'Kurangi loop',
            text: '−',
            enabled: _additionalLoops > 0,
            color: textColor,
            onTap: () => _changeLoopCount(_additionalLoops - 1),
          ),
          SizedBox(
            width: 36,
            child: Text(
              '$_additionalLoops',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: textColor,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          _LoopStepperAction(
            label: 'Tambah loop',
            text: '+',
            enabled: _additionalLoops < 10,
            color: textColor,
            onTap: () => _changeLoopCount(_additionalLoops + 1),
          ),
        ],
      ),
    );
  }

  Widget _buildNotesField(ColorScheme colors, {required bool setup}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? colors.surface : Colors.white;
    final borderColor = isDark
        ? colors.outlineVariant
        : const Color(0xFFE5EAF2);
    if (setup) {
      return Container(
        height: 185,
        padding: const EdgeInsets.fromLTRB(14, 13, 14, 12),
        decoration: BoxDecoration(
          color: cardColor,
          border: Border.all(color: borderColor),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'notes',
              style: TextStyle(
                color: isDark ? colors.onSurface : const Color(0xFF172033),
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: TextField(
                controller: _notesController,
                minLines: null,
                maxLines: null,
                expands: true,
                textCapitalization: TextCapitalization.sentences,
                textAlignVertical: TextAlignVertical.top,
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: EdgeInsets.zero,
                  isDense: true,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: TextField(
          controller: _notesController,
          enabled: _isRunning && !_isSaving,
          minLines: 3,
          maxLines: 5,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            labelText: 'Catatan sesi',
            alignLabelWithHint: true,
            border: InputBorder.none,
            prefixIcon: Padding(
              padding: const EdgeInsets.only(bottom: 48),
              child: Icon(Icons.notes_rounded, color: colors.primary),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTimer(ColorScheme colors) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
      children: [
        if (_session.notificationMessage != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              _session.notificationMessage!,
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.onSurfaceVariant),
            ),
          ),
        Align(
          child: Chip(
            avatar: Icon(
              _session.isWork
                  ? Icons.menu_book_outlined
                  : Icons.coffee_outlined,
              size: 18,
              color: colors.onPrimaryContainer,
            ),
            label: Text(_session.isWork ? 'WORK' : 'REST'),
            backgroundColor: colors.primaryContainer,
            side: BorderSide.none,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          _nameController.text.trim(),
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineSmall
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 24),
        ValueListenableBuilder<int>(
          valueListenable: _session.remaining,
          builder: (context, seconds, _) {
            final progress = (seconds / _session.phaseSeconds).clamp(0.0, 1.0);
            return SizedBox(
              height: 250,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 236,
                    height: 236,
                    child: CircularProgressIndicator(
                      value: progress,
                      strokeWidth: 10,
                      strokeCap: StrokeCap.round,
                      backgroundColor: colors.surfaceContainerHighest,
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _isPaused ? 'DIJEDA' : 'SISA WAKTU',
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(
                              color: colors.onSurfaceVariant,
                              letterSpacing: 1.1,
                            ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        formatPomodoroTime(seconds),
                        style: Theme.of(context).textTheme.displaySmall
                            ?.copyWith(
                              fontWeight: FontWeight.w700,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                      ),
                      Text(
                        _session.isWork
                            ? 'Waktunya fokus'
                            : 'Waktunya istirahat',
                        style: TextStyle(color: colors.onSurfaceVariant),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 8),
        Text(
          'Putaran ${_session.currentRound} dari ${_session.roundCount}',
          textAlign: TextAlign.center,
          style: TextStyle(color: colors.onSurfaceVariant),
        ),
        const SizedBox(height: 18),
        _buildNotesField(colors, setup: false),
        const SizedBox(height: 20),
        Row(
          children: [
            IconButton.outlined(
              onPressed: _isSaving ? null : _confirmStop,
              icon: const Icon(Icons.stop_rounded),
              tooltip: 'Hentikan sesi',
              style: IconButton.styleFrom(fixedSize: const Size(56, 56)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton.icon(
                onPressed: _isSaving ? null : _session.togglePause,
                icon: Icon(
                  _isPaused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                ),
                label: Text(_isPaused ? 'Lanjutkan' : 'Jeda'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(56),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Text(
          switch ((
            _session.isWork,
            _session.currentRound == _session.roundCount,
          )) {
            (true, _) => 'Setelah work selesai, rest akan dimulai otomatis.',
            (false, true) => 'Sesi akan selesai setelah istirahat.',
            (false, false) => 'Work berikutnya akan dimulai otomatis.',
          },
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: colors.onSurfaceVariant),
        ),
      ],
    );
  }

  Widget _buildFinished(ColorScheme colors) {
    final completed = _finalStatus == 'completed';
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              completed ? Icons.check_circle_rounded : Icons.pause_circle,
              size: 68,
              color: completed ? colors.primary : colors.tertiary,
            ),
            const SizedBox(height: 16),
            Text(
              completed ? 'Sesi selesai!' : 'Sesi dihentikan',
              style: Theme.of(context).textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              _nameController.text.trim(),
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.onSurfaceVariant),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _openHistory,
              icon: const Icon(Icons.history_rounded),
              label: const Text('Lihat riwayat'),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => setState(() => _showResult = false),
              child: const Text('Atur sesi baru'),
            ),
          ],
        ),
      ),
    );
  }
}

class _LoopingNumberPicker extends StatefulWidget {
  final int value;
  final int max;
  final ValueChanged<int> onChanged;

  const _LoopingNumberPicker({
    required this.value,
    required this.max,
    required this.onChanged,
  });

  @override
  State<_LoopingNumberPicker> createState() => _LoopingNumberPickerState();
}

class _LoopingNumberPickerState extends State<_LoopingNumberPicker> {
  late final FixedExtentScrollController _controller =
      FixedExtentScrollController(initialItem: widget.value);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: 84,
      height: 114,
      clipBehavior: Clip.hardEdge,
      decoration: BoxDecoration(
        color: isDark ? colors.surfaceContainerLow : const Color(0xFFF3F6FC),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Stack(
        children: [
          Positioned(
            left: 8,
            right: 8,
            top: 34,
            height: 46,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: isDark
                    ? colors.primaryContainer
                    : const Color(0xFFEAF0FF),
                borderRadius: BorderRadius.circular(6),
              ),
            ),
          ),
          ListWheelScrollView.useDelegate(
            controller: _controller,
            itemExtent: 38,
            diameterRatio: 1000,
            perspective: 0.0001,
            physics: const FixedExtentScrollPhysics(),
            onSelectedItemChanged: (index) =>
                widget.onChanged(index % (widget.max + 1)),
            childDelegate: ListWheelChildLoopingListDelegate(
              children: List.generate(widget.max + 1, (index) {
                final isSelected = index == widget.value;
                final label = Text(
                  index.toString().padLeft(2, '0'),
                  style: TextStyle(
                    color: isSelected
                        ? colors.primary
                        : (isDark
                              ? colors.onSurfaceVariant
                              : const Color(0xFF66738A)),
                    fontSize: isSelected ? 34 : 20,
                    fontWeight: isSelected
                        ? FontWeight.bold
                        : FontWeight.normal,
                  ),
                );
                return Center(
                  child: isSelected
                      ? Transform.translate(
                          offset: const Offset(0, -4),
                          child: label,
                        )
                      : label,
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}

class _LoopStepperAction extends StatelessWidget {
  final String label;
  final String text;
  final bool enabled;
  final Color color;
  final VoidCallback onTap;

  const _LoopStepperAction({
    required this.label,
    required this.text,
    required this.enabled,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          width: 44,
          height: 52,
          child: Center(
            child: Text(
              text,
              style: TextStyle(
                color: enabled ? color : color.withValues(alpha: 0.4),
                fontSize: 26,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
