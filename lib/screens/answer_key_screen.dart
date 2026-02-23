import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:optik_okuyucu_son/services/storage_service.dart';
import 'package:optik_okuyucu_son/screens/answer_keys_archive_screen.dart';
import 'package:optik_okuyucu_son/widgets/answer_choice_bar.dart';

class AnswerKeyScreen extends StatefulWidget {
  const AnswerKeyScreen({super.key});

  @override
  State<AnswerKeyScreen> createState() => _AnswerKeyScreenState();
}

class _AnswerKeyScreenState extends State<AnswerKeyScreen> {
  final TextEditingController _questionCount = TextEditingController(text: '20');
  final TextEditingController _keyName = TextEditingController();
  final List<String> _choices = const ['A', 'B', 'C', 'D', 'E'];
  final List<String> _booklets = const ['A', 'B'];
  final Map<String, List<String?>> _answers = {
    'A': List<String?>.filled(20, null),
    'B': List<String?>.filled(20, null),
  };
  String _activeBooklet = 'A';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final json = await StorageService.instance.readJson(StorageKeys.answerKey);
    if (json == null) return;
    final count = (json['count'] as int?) ?? 20;
    final booklets = (json['booklets'] as List?)?.cast<String>() ?? _booklets;
    final name = (json['name'] as String?) ?? '';
    final answers = (json['answers'] as Map?)?.map(
          (key, value) => MapEntry(key.toString(), (value as List?)?.cast<String?>() ?? <String?>[]),
        ) ?? _answers;
    setState(() {
      _questionCount.text = count.toString();
      _keyName.text = name;
      _activeBooklet = booklets.first;
      _answers.clear();
      _answers.addAll(answers);
    });
  }

  Future<void> _save() async {
    final count = int.tryParse(_questionCount.text.trim()) ?? 20;
    for (final b in _booklets) {
      if (_answers[b]!.length != count) {
        _answers[b] = List<String?>.filled(count, null);
      }
    }
    final nowIso = DateTime.now().toIso8601String();
    final name = _keyName.text.trim().isEmpty ? 'Anahtar $nowIso' : _keyName.text.trim();
    final toSave = {
      'count': count,
      'choices': _choices,
      'booklets': _booklets,
      'answers': _answers,
      'savedAt': nowIso,
      'name': name,
    };
    await StorageService.instance.saveJson(StorageKeys.answerKey, toSave);
    // Append to answer keys list
    final list = await StorageService.instance.readStringList(StorageKeys.answerKeysList);
    list.add(jsonEncode(toSave));
    await StorageService.instance.saveStringList(StorageKeys.answerKeysList, list);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Cevap anahtarı kaydedildi')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final int count = int.tryParse(_questionCount.text.trim()) ?? 20;
    final answers = _answers[_activeBooklet]!;
    if (answers.length != count) {
      _answers[_activeBooklet] = List<String?>.from(
        answers.take(count).followedBy(List<String?>.filled(count - answers.length, null)),
      );
    }
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: OutlinedButton.icon(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const AnswerKeysArchiveScreen()),
                );
              },
              icon: const Icon(Icons.list_alt_outlined),
              label: const Text('Anahtar Arşivi'),
            ),
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: TextField(
                controller: _keyName,
                decoration: const InputDecoration(
                  labelText: 'Anahtar Adı',
                  border: OutlineInputBorder(),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _questionCount,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Soru Sayısı',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 12),
              AnswerChoiceBar(
                choices: _booklets,
                value: _activeBooklet,
                includeEmpty: false,
                onChanged: (v) {
                  if (v == null) return;
                  setState(() => _activeBooklet = v);
                },
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: Card(
              child: ListView.separated(
                itemCount: count,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final q = index + 1;
                  final selected = _answers[_activeBooklet]![index];
                  return ListTile(
                    title: Text('Soru $q'),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: AnswerChoiceBar(
                        choices: _choices,
                        value: selected,
                        onChanged: (v) => setState(() => _answers[_activeBooklet]![index] = v),
                        includeEmpty: true,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.save_outlined),
              label: const Text('Kaydet'),
            ),
          ),
        ],
      ),
    );
  }
}


