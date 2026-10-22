
import 'package:flutter/material.dart';

import 'dashboard_screen.dart';
import 'settings_screen.dart';
import 'task_form_screen.dart';
import 'task_list_screen.dart';

class MainScreen extends StatefulWidget {
  final bool isDarkMode;
  final ValueChanged<bool> onThemeChanged;
  final int accentColor;
  final ValueChanged<int> onAccentColorChanged;

  const MainScreen({
    super.key,
    required this.isDarkMode,
    required this.onThemeChanged,
    required this.accentColor,
    required this.onAccentColorChanged,
  });

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;

  late final List<Widget> _pages = [
    DashboardScreen(
      onAddTask: _openAddTask,
      onSettings: _openSettings,
    ),
    TaskListScreen(
      onAddTask: _openAddTask,
    ),
    const TaskListScreen(
      completedOnly: true,
    ),
  ];

  Future<void> _openAddTask() async {
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => const TaskFormScreen(),
      ),
    );
  }

  Future<void> _openSettings() async {
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => SettingsScreen(
          isDarkMode: widget.isDarkMode,
          onThemeChanged: widget.onThemeChanged,
          accentColor: widget.accentColor,
          onAccentColorChanged: widget.onAccentColorChanged,
        ),
      ),
    );

    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: IndexedStack(
          index: _selectedIndex,
          children: _pages,
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() => _selectedIndex = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(Icons.list_alt_outlined),
            selectedIcon: Icon(Icons.list_alt_rounded),
            label: 'Tugas',
          ),
          NavigationDestination(
            icon: Icon(Icons.check_circle_outline),
            selectedIcon: Icon(Icons.check_circle),
            label: 'Selesai',
          ),
        ],
      ),
    );
  }
}
