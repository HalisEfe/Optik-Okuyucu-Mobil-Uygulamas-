import 'package:flutter/material.dart';

class ResultDetailScreen extends StatelessWidget {
  const ResultDetailScreen({super.key, required this.resultJson});

  final Map<String, Object?> resultJson;

  @override
  Widget build(BuildContext context) {
    final selections = (resultJson['selections'] as List?)?.cast<String?>() ?? const <String?>[];
    final keyAnswers = (resultJson['keyAnswers'] as List?)?.cast<String?>() ?? const <String?>[];
    final count = selections.length;
    return Scaffold(
      appBar: AppBar(title: const Text('Soru Detayları')),
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: ListView.separated(
          itemCount: count,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final q = index + 1;
            final sel = selections[index];
            final ans = index < keyAnswers.length ? keyAnswers[index] : null;
            final bool isCorrect = sel != null && ans != null && sel == ans;
            final bool isEmpty = sel == null;
            final Color tint = isEmpty
                ? Colors.grey
                : isCorrect
                    ? Colors.green
                    : Colors.redAccent;
            return Card(
              child: ListTile(
                leading: CircleAvatar(backgroundColor: tint.withOpacity(0.15), child: Text('$q', style: TextStyle(color: tint))),
                title: Text('Seçim: ${sel ?? '-'}', style: TextStyle(color: tint, fontWeight: FontWeight.w600)),
                subtitle: Text('Doğru: ${ans ?? '-'}'),
                trailing: Icon(isEmpty ? Icons.help_outline : (isCorrect ? Icons.check_circle : Icons.cancel), color: tint),
              ),
            );
          },
        ),
      ),
    );
  }
}


