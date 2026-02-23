import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:optik_okuyucu_son/services/storage_service.dart';

class AnswerKeysArchiveScreen extends StatefulWidget {
  const AnswerKeysArchiveScreen({super.key});

  @override
  State<AnswerKeysArchiveScreen> createState() => _AnswerKeysArchiveScreenState();
}

class _AnswerKeysArchiveScreenState extends State<AnswerKeysArchiveScreen> {
  List<Map<String, Object?>> _keys = const [];
  Map<String, Object?>? _active;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await StorageService.instance.readStringList(StorageKeys.answerKeysList);
    final parsed = <Map<String, Object?>>[];
    for (final s in list) {
      try {
        parsed.add((jsonDecode(s) as Map).cast<String, Object?>());
      } catch (_) {}
    }
    final active = await StorageService.instance.readJson(StorageKeys.answerKey);
    setState(() {
      _keys = parsed;
      _active = active;
    });
  }

  Future<void> _setActive(int index) async {
    final item = _keys[index];
    await StorageService.instance.saveJson(StorageKeys.answerKey, item);
    await _load();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Aktif anahtar güncellendi')));
  }

  Future<void> _rename(int index) async {
    final current = _keys[index];
    final controller = TextEditingController(text: (current['name'] as String?) ?? '');
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Anahtarı Yeniden Adlandır'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(labelText: 'Ad'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('İptal')),
          FilledButton(onPressed: () => Navigator.pop(context, controller.text.trim()), child: const Text('Kaydet')),
        ],
      ),
    );
    if (result == null) return;
    current['name'] = result.isEmpty ? (current['name'] ?? '') : result;
    await _persist();
    await _load();
  }

  Future<void> _delete(int index) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Silinsin mi?'),
        content: const Text('Bu cevap anahtarı arşivden silinecek.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('İptal')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Sil')),
        ],
      ),
    );
    if (confirm != true) return;
    _keys.removeAt(index);
    await _persist();
    await _load();
  }

  Future<void> _persist() async {
    final list = _keys.map((e) => jsonEncode(e)).toList();
    await StorageService.instance.saveStringList(StorageKeys.answerKeysList, list);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Cevap Anahtarları')),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView.separated(
          padding: const EdgeInsets.all(8),
          itemCount: _keys.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final item = _keys[index];
            final name = (item['name'] as String?) ?? 'Anahtar ${index + 1}';
            final savedAt = (item['savedAt'] as String?) ?? '';
            final bool isActive = (_active != null) && jsonEncode(_active) == jsonEncode(item);
            return Card(
              child: ListTile(
                title: Text(name, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(savedAt),
                leading: isActive ? const Icon(Icons.check_circle, color: Colors.green) : const Icon(Icons.key_outlined),
                trailing: PopupMenuButton<String>(
                  onSelected: (value) {
                    switch (value) {
                      case 'active':
                        _setActive(index);
                        break;
                      case 'rename':
                        _rename(index);
                        break;
                      case 'delete':
                        _delete(index);
                        break;
                    }
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(value: 'active', child: Text('Aktif yap')),
                    const PopupMenuItem(value: 'rename', child: Text('Yeniden adlandır')),
                    const PopupMenuItem(value: 'delete', child: Text('Sil')), 
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}


