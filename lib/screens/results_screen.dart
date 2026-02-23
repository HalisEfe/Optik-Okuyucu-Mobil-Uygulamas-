import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:optik_okuyucu_son/services/storage_service.dart';
import 'package:optik_okuyucu_son/screens/result_detail_screen.dart';
import 'package:lottie/lottie.dart';

class ResultsScreen extends StatefulWidget {
  const ResultsScreen({super.key});

  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends State<ResultsScreen> {
  List<Map<String, Object?>> _results = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await StorageService.instance.readStringList(StorageKeys.results);
    setState(() {
      _results = list
          .map((s) => jsonDecode(s))
          .whereType<Map<String, Object?>>()
          .toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_results.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Lottie.network('https://assets8.lottiefiles.com/packages/lf20_qp1q7mct.json', height: 180),
              const SizedBox(height: 12),
              const Text('Henüz sonuç yok'),
            ],
          ),
        ),
      );
    }
    _results.sort((a, b) {
      final an = ((a['studentName'] ?? '') as String).toLowerCase();
      final bn = ((b['studentName'] ?? '') as String).toLowerCase();
      if (an.isNotEmpty || bn.isNotEmpty) {
        final cmp = an.compareTo(bn);
        if (cmp != 0) return cmp;
      }
      return ((a['studentNumber'] ?? '') as String).compareTo((b['studentNumber'] ?? '') as String);
    });
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.all(8),
        itemBuilder: (context, index) {
          final r = _results[index];
          final student = (r['studentNumber'] ?? '-') as String;
          final name = (r['studentName'] ?? '') as String;
          final displayTitle = name.isNotEmpty ? name : student;

          return Dismissible(
            key: ValueKey(r['time'] ?? index.toString()),
            direction: DismissDirection.endToStart,
            background: Container(
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(color: Colors.redAccent, borderRadius: BorderRadius.circular(16)),
              child: const Icon(Icons.delete_outline, color: Colors.white),
            ),
            onDismissed: (_) async {
              final list = await StorageService.instance.readStringList(StorageKeys.results);
              final encoded = jsonEncode(r);
              final idx = list.indexOf(encoded);
              if (idx >= 0) {
                list.removeAt(idx);
              } else {
                final time = (r['time'] ?? '') as String;
                list.removeWhere((e) {
                  try {
                    final m = jsonDecode(e) as Map<String, dynamic>;
                    return m['studentNumber'] == student && m['time'] == time;
                  } catch (_) {
                    return false;
                  }
                });
              }
              await StorageService.instance.saveStringList(StorageKeys.results, list);
              if (!mounted) return;
              setState(() => _results.removeAt(index));
            },
            child: InkWell(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ResultDetailScreen(resultJson: r),
                  ),
                );
              },
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  child: Row(
                    children: [
                      const CircleAvatar(
                        radius: 18,
                        child: Icon(Icons.person_outline, size: 20),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          displayTitle,
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemCount: _results.length,
      ),
    );
  }
}
