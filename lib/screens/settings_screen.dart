import 'package:flutter/material.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.themeMode, required this.onThemeModeChanged, required this.semanticsEnabled, required this.onSemanticsChanged});

  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;
  final bool semanticsEnabled;
  final ValueChanged<bool> onSemanticsChanged;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ayarlar')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Card(
            child: Column(
              children: [
                RadioListTile<ThemeMode>(
                  value: ThemeMode.system,
                  groupValue: themeMode,
                  onChanged: (m) => onThemeModeChanged(m ?? ThemeMode.system),
                  title: const Text('Sistem Teması'),
                ),
                const Divider(height: 1),
                RadioListTile<ThemeMode>(
                  value: ThemeMode.light,
                  groupValue: themeMode,
                  onChanged: (m) => onThemeModeChanged(m ?? ThemeMode.system),
                  title: const Text('Açık Tema'),
                ),
                const Divider(height: 1),
                RadioListTile<ThemeMode>(
                  value: ThemeMode.dark,
                  groupValue: themeMode,
                  onChanged: (m) => onThemeModeChanged(m ?? ThemeMode.system),
                  title: const Text('Koyu Tema'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: SwitchListTile(
              value: semanticsEnabled,
              onChanged: onSemanticsChanged,
              title: const Text('Erişilebilirlik Semantics'),
              subtitle: const Text('Açıkken Windows terminalinde AXTree logları çıkabilir'),
            ),
          ),
        ],
      ),
    );
  }
}


