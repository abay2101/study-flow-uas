import 'package:flutter/material.dart';

import '../services/preferences_service.dart';

class SettingsScreen extends StatefulWidget {
  final bool isDarkMode;
  final ValueChanged<bool> onThemeChanged;
  final int accentColor;
  final ValueChanged<int> onAccentColorChanged;

  const SettingsScreen({
    super.key,
    required this.isDarkMode,
    required this.onThemeChanged,
    required this.accentColor,
    required this.onAccentColorChanged,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final PreferencesService _preferences = PreferencesService();
  final TextEditingController _nameController = TextEditingController();

  static const List<Color> _accentColors = [
    Color(0xFF356AE6), // Biru
    Color(0xFF00897B), // Teal
    Color.fromARGB(255, 102, 63, 169), // Ungu
    Color(0xFFE65100), // Oranye
    Color(0xFFD81B60), // Merah muda
    Color(0xFF546E7A), // Abu-abu kebiruan
  ];

  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadName();
  }

  Future<void> _loadName() async {
    try {
      final name = await _preferences.getUserName();

      if (!mounted) return;

      _nameController.text = name;
    } catch (error) {
      debugPrint('GAGAL MEMUAT NAMA: $error');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _saveName() async {
    final name = _nameController.text.trim();

    if (name.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Nama tidak boleh kosong.')));
      return;
    }

    setState(() => _isSaving = true);

    try {
      await _preferences.saveUserName(name);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nama pengguna berhasil disimpan.')),
      );

      Navigator.pop(context, true);
    } catch (error, stackTrace) {
      debugPrint('GAGAL MENYIMPAN NAMA: $error');
      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menyimpan nama: $error'),
          duration: const Duration(seconds: 6),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _selectAccentColor(Color color) async {
    if (color.toARGB32() == widget.accentColor) return;

    widget.onAccentColorChanged(color.toARGB32());

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Warna aksen berhasil diubah.'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Preferensi aplikasi',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text('Atur nama dan tampilan StudyFlow sesuai kebutuhanmu.'),
          const SizedBox(height: 24),

          TextField(
            controller: _nameController,
            enabled: !_isLoading && !_isSaving,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Nama pengguna',
              prefixIcon: Icon(Icons.person_outline),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),

          FilledButton(
            onPressed: _isLoading || _isSaving ? null : _saveName,
            child: Text(_isSaving ? 'Menyimpan...' : 'Simpan nama'),
          ),

          const SizedBox(height: 28),
          const Divider(),

          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            secondary: const Icon(Icons.dark_mode_outlined),
            title: const Text('Tema gelap'),
            subtitle: const Text('Gunakan tampilan gelap untuk aplikasi.'),
            value: widget.isDarkMode,
            onChanged: widget.onThemeChanged,
          ),

          const Divider(),
          const SizedBox(height: 12),

          const Text(
            'Warna aksen',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          const Text(
            'Pilih warna utama untuk tombol, ikon aktif, '
            'dan elemen aplikasi lainnya.',
          ),
          const SizedBox(height: 16),

          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: _accentColors.map((color) {
              final isSelected = color.toARGB32() == widget.accentColor;

              return Tooltip(
                message: _colorName(color),
                child: InkWell(
                  onTap: () => _selectAccentColor(color),
                  customBorder: const CircleBorder(),
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isSelected
                            ? Theme.of(context).colorScheme.onSurface
                            : Colors.transparent,
                        width: 3,
                      ),
                    ),
                    child: isSelected
                        ? const Icon(Icons.check, color: Colors.white)
                        : null,
                  ),
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: 12),
          const Divider(),

          const ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.info_outline),
            title: Text('StudyFlow'),
            subtitle: Text('Aplikasi pengelola tugas mahasiswa'),
          ),
        ],
      ),
    );
  }

  String _colorName(Color color) {
    switch (color.toARGB32()) {
      case 0xFF356AE6:
        return 'Biru';
      case 0xFF00897B:
        return 'Teal';
      case 0xFF663FA9:
        return 'Ungu';
      case 0xFFE65100:
        return 'Oranye';
      case 0xFFD81B60:
        return 'Merah muda';
      case 0xFF546E7A:
        return 'Abu-abu kebiruan';
      default:
        return 'Warna aksen';
    }
  }
}
