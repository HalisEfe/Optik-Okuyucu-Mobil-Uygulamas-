import 'package:flutter/material.dart';

class AnimatedScanBadge extends StatefulWidget {
  const AnimatedScanBadge({super.key, this.size = 180});
  final double size;

  @override
  State<AnimatedScanBadge> createState() => _AnimatedScanBadgeState();
}

class _AnimatedScanBadgeState extends State<AnimatedScanBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final double s = widget.size;
    final Color accent = const Color(0xFF22FF88);
    final Color paper = Theme.of(context).cardColor;
    final Color ink = Theme.of(context).colorScheme.primary;

    return SizedBox(
      width: s,
      height: s,
      child: Center(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Container(
            width: s * 0.72,
            height: s * 0.84,
            color: paper,
            child: Stack(
              children: [
                Positioned.fill(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _line(ink, 0.66),
                        const SizedBox(height: 10),
                        _line(ink, 0.52),
                        const SizedBox(height: 10),
                        _line(ink, 0.74),
                        const SizedBox(height: 10),
                        _line(ink, 0.42),
                        const Spacer(),
                      ],
                    ),
                  ),
                ),
                AnimatedBuilder(
                  animation: _ctrl,
                  builder: (context, _) {
                    final y = (_ctrl.value) * (s * 0.84 - 3);
                    return Positioned(
                      left: 0,
                      right: 0,
                      top: y,
                      child: Container(
                        height: 3,
                        color: accent,
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _line(Color ink, double widthFactor) {
    final Color c = ink.withValues(alpha: 0.75);
    return FractionallySizedBox(
      widthFactor: widthFactor,
      child: Container(
        height: 8,
        decoration: BoxDecoration(
          color: c,
          borderRadius: BorderRadius.circular(6),
        ),
      ),
    );
  }
}


