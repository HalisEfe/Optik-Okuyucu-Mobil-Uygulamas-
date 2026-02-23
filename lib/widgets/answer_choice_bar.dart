import 'package:flutter/material.dart';

class AnswerChoiceBar extends StatelessWidget {
  const AnswerChoiceBar({
    super.key,
    required this.choices,
    required this.value,
    required this.onChanged,
    this.includeEmpty = true,
  });

  final List<String> choices; // e.g., [A,B,C,D,E]
  final String? value; // null means empty
  final ValueChanged<String?> onChanged;
  final bool includeEmpty;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final items = <String?>[...choices.map((c) => c), if (includeEmpty) null];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: items.map((v) {
          final bool selected = v == value;
          final String label = v ?? 'Boş';
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: InkWell(
              borderRadius: BorderRadius.circular(24),
              onTap: () => onChanged(v),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOut,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: selected ? colorScheme.primary.withOpacity(0.12) : colorScheme.surface,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: selected ? colorScheme.primary : colorScheme.outlineVariant,
                    width: 1,
                  ),
                  boxShadow: selected
                      ? [
                          BoxShadow(
                            color: colorScheme.primary.withOpacity(0.18),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ]
                      : null,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: 8,
                      height: 8,
                      margin: const EdgeInsets.only(right: 8),
                      decoration: BoxDecoration(
                        color: selected ? colorScheme.primary : colorScheme.outline,
                        shape: BoxShape.circle,
                      ),
                    ),
                    Text(
                      label,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: selected ? colorScheme.primary : null,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}


