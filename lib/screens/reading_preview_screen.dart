import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:optik_okuyucu_son/services/omr_service.dart';

class ReadingPreviewScreen extends StatefulWidget {
  const ReadingPreviewScreen({super.key, required this.imageFilePath, required this.selections});

  final String imageFilePath;
  final List<String?> selections;

  @override
  State<ReadingPreviewScreen> createState() => _ReadingPreviewScreenState();
}

class _ReadingPreviewScreenState extends State<ReadingPreviewScreen> {
  Map<String, Object?>? _template;
  int? _imgW;
  int? _imgH;
  // Per-area adjustments: dx, dy, dw, dh in normalized units
  final Map<String, List<double>> _adj = {
    'student_number': [0.0, 0.0, 0.0, 0.0],
    'answers.left': [0.0, 0.0, 0.0, 0.0],
    'answers.right': [0.0, 0.0, 0.0, 0.0],
    'student_name': [0.0, 0.0, 0.0, 0.0],
  };
  String _activeArea = 'student_number';
  List<int?> _studentRows = const [];
  String _studentText = '';
  String _studentName = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    // Load template from storage. Route arguments (if any) are handled in build.
    final Map<String, Object?>? tpl = await OmrService.instance.loadTemplate();
    int? dw;
    int? dh;
    try {
      final bytes = await File(widget.imageFilePath).readAsBytes();
      final decoded = img.decodeImage(bytes);
      dw = decoded?.width;
      dh = decoded?.height;
    } catch (_) {
      // ignore
    }
    if (!mounted) return;
    setState(() {
      _template = tpl;
      _imgW = dw ?? 1000; // fallback to ensure preview opens
      _imgH = dh ?? 1400;
    });
  }

  @override
  Widget build(BuildContext context) {
    final template = _template;
    final w = _imgW, h = _imgH;
    // If route carries parsed data, capture studentRows once
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is Map<String, Object?> && (_studentRows.isEmpty || _studentText.isEmpty || _studentName.isEmpty)) {
      final rows = args['studentRows'] as List?;
      if (rows != null) {
        _studentRows = rows.cast<int?>();
      }
      final txt = args['studentNumber'] as String?;
      if (txt != null) _studentText = txt;
      final name = args['studentName'] as String?;
      if (name != null) _studentName = name;
      // If template not yet loaded but came via args, set it immediately
      if (_template == null && args['template'] is Map) {
        _template = (args['template'] as Map).cast<String, Object?>();
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Okuma Önizleme')),
      body: w == null || h == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                AspectRatio(
                  aspectRatio: w / h,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final width = constraints.maxWidth;
                      final height = constraints.maxHeight;
                      return Stack(
                        fit: StackFit.expand,
                        children: [
                          Hero(
                            tag: 'scan-image',
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.file(File(widget.imageFilePath), fit: BoxFit.fill),
                            ),
                          ),
                          if (template != null) _buildOverlays(template, width, height),
                          if (template != null) _buildSelections(template, width, height),
                          if (template != null) _buildNameOverlay(template, width, height),
                          if (template != null) _buildStudentNumberMarkers(template, width, height),
                          if (_studentText.isNotEmpty)
                            Positioned(
                              left: 8,
                              top: 8,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: Colors.black.withOpacity(0.55),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text('Öğrenci No: '+_studentText, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                              ),
                            ),
                          if (_studentName.isNotEmpty)
                            Positioned(
                              left: 8,
                              top: _studentText.isNotEmpty ? 44 : 8,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: Colors.black.withOpacity(0.55),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text('İsim: '+_studentName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                              ),
                            ),
                          Positioned(
                            right: 8,
                            top: 8,
                            child: FilledButton.tonal(
                              onPressed: () async {
                                // Re-run name OCR using adjusted template
                                final tpl = template;
                                if (tpl == null) return;
                                final baseName = (tpl['student_name'] as Map<String, Object?>?);
                                if (baseName == null) return;
                                final adjusted = _applyAdj('student_name', baseName);
                                final merged = <String, Object?>{...tpl, 'student_name': adjusted};
                                try {
                                  final bytes = await File(widget.imageFilePath).readAsBytes();
                                  final decoded = img.decodeImage(bytes);
                                  if (decoded == null) return;
                                  final fresh = await OmrService.instance.readNameFromImage(decoded, merged);
                                  if (!mounted) return;
                                  setState(() => _studentName = fresh);
                                } catch (_) {}
                              },
                              child: const Text('İsmi Yenile'),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    const _Legend(color: Color(0x5500BCD4), label: 'Öğrenci Numara'),
                    const _Legend(color: Color(0x55FF9800), label: 'Cevaplar Sol'),
                    const _Legend(color: Color(0x559C27B0), label: 'Cevaplar Sağ'),
                    _Controls(
                      activeArea: _activeArea,
                      onAreaChanged: (v) => setState(() => _activeArea = v),
                      values: _adj,
                      onChange: (k, i, delta) => setState(() {
                        _adj[k]![i] += delta;
                      }),
                      onReset: (k) => setState(() => _adj[k] = [0, 0, 0, 0]),
                      onSave: () async {
                        final override = _currentOverride(template ?? const <String, Object?>{});
                        await OmrService.instance.saveTemplateOverride(override);
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Şablon kaydedildi')));
                      },
                      onClear: () async {
                        await OmrService.instance.clearTemplateOverride();
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Şablon sıfırlandı')));
                      },
                    ),
                  ],
                ),
              ],
            ),
    );
  }

  Widget _buildOverlays(Map<String, Object?> tpl, double width, double height) {
    final List<Widget> children = [];
    // Student number box
    final sn = tpl['student_number'] as Map<String, Object?>?;
    if (sn != null) {
      children.add(_rect(_applyAdj('student_number', sn), const Color(0x5500BCD4), width, height));
    }
    // Student name box
    final name = tpl['student_name'] as Map<String, Object?>?;
    if (name != null) {
      children.add(_rect(_applyAdj('student_name', name), const Color(0x553498DB), width, height));
    }
    // Answers boxes (left/right)
    final answers = tpl['answers'] as Map<String, Object?>?;
    if (answers != null) {
      final left = answers['left'] as Map<String, Object?>?;
      final right = answers['right'] as Map<String, Object?>?;
      if (left != null) {
        children.add(_rect(_applyAdj('answers.left', left), const Color(0x55FF9800), width, height));
      }
      if (right != null) {
        children.add(_rect(_applyAdj('answers.right', right), const Color(0x559C27B0), width, height));
      }
    }
    // Student number marker grid (optional simple grid to help alignment)
    final sn2 = tpl['student_number'] as Map<String, Object?>?;
    if (sn2 != null) {
      final s = _applyAdj('student_number', sn2);
      final cols = (sn2['columns'] as num?)?.toInt() ?? 10;
      final rows = (sn2['rows'] as num?)?.toInt() ?? 10;
      final double ax = (s['x'] as num).toDouble();
      final double ay = (s['y'] as num).toDouble();
      final double aw = (s['w'] as num).toDouble();
      final double ah = (s['h'] as num).toDouble();
      for (int c = 0; c < cols; c++) {
        for (int r = 0; r < rows; r++) {
          children.add(Positioned(
            left: (ax * width + c * (aw * width) / cols) + 2,
            top: (ay * height + r * (ah * height) / rows) + 2,
            width: (aw * width) / cols - 4,
            height: (ah * height) / rows - 4,
            child: Container(
              decoration: BoxDecoration(
                border: Border.all(color: Colors.cyan.withOpacity(0.3), width: 1),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ));
        }
      }
    }
    return IgnorePointer(child: Stack(children: children));
  }

  Widget _rect(Map<String, Object?> area, Color color, double width, double height) {
    final double x = (area['x'] as num).toDouble();
    final double y = (area['y'] as num).toDouble();
    final double w = (area['w'] as num).toDouble();
    final double h = (area['h'] as num).toDouble();
    return Positioned(
      left: x * width,
      top: y * height,
      width: w * width,
      height: h * height,
      child: Container(
        decoration: BoxDecoration(
          border: Border.all(color: color.withOpacity(0.8), width: 2),
          color: color,
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
  }

  Widget _buildSelections(Map<String, Object?> tpl, double width, double height) {
    final answers = tpl['answers'] as Map<String, Object?>?;
    if (answers == null) return const SizedBox.shrink();
    final left = answers['left'] as Map<String, Object?>?;
    final right = answers['right'] as Map<String, Object?>?;
    final choices = (answers['choices'] as List).cast<String>();
    final int total = (answers['total'] as num?)?.toInt() ?? widget.selections.length;
    final int leftRows = (answers['leftRows'] as num?)?.toInt() ?? ((left?['rows'] as num?)?.toInt() ?? (total ~/ 2));
    final List<Widget> markers = [];

    void addColumn(Map<String, Object?> area, int startIndex) {
      final ax = (area['x'] as num).toDouble();
      final ay = (area['y'] as num).toDouble();
      final aw = (area['w'] as num).toDouble();
      final ah = (area['h'] as num).toDouble();
      final areaRows = (area['rows'] as num?)?.toInt() ?? ((startIndex == 0) ? leftRows : (total - leftRows));
      final rowHeight = (ah * height) / areaRows;
      final colWidth = (aw * width) / choices.length;
      for (int r = 0; r < areaRows; r++) {
        final qIndex = startIndex + r;
        if (qIndex >= widget.selections.length) break;
        final sel = widget.selections[qIndex];
        if (sel == null) continue;
        final c = choices.indexOf(sel);
        if (c < 0) continue;
        final leftPos = ax * width + c * colWidth;
        final topPos = ay * height + r * rowHeight;
        markers.add(Positioned(
          left: leftPos + colWidth * 0.25,
          top: topPos + rowHeight * 0.2,
          width: colWidth * 0.5,
          height: rowHeight * 0.6,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              color: Colors.black.withOpacity(0.7),
            ),
          ),
        ));
      }
    }

    if (left != null) addColumn(_applyAdj('answers.left', left), 0);
    if (right != null) addColumn(_applyAdj('answers.right', right), leftRows);

    return IgnorePointer(child: Stack(children: markers));
  }

  Widget _buildStudentNumberMarkers(Map<String, Object?> tpl, double width, double height) {
    final sn = tpl['student_number'] as Map<String, Object?>?;
    if (sn == null) return const SizedBox.shrink();
    // Consume rows from latest OMR parse if available via saved overlay? For now, draw nothing; will be set via navigation args later.
    if (_studentRows.isEmpty) return const SizedBox.shrink();
    final s = _applyAdj('student_number', sn);
    final cols = (sn['columns'] as num?)?.toInt() ?? 10;
    final rows = (sn['rows'] as num?)?.toInt() ?? 10;
    final double ax = (s['x'] as num).toDouble();
    final double ay = (s['y'] as num).toDouble();
    final double aw = (s['w'] as num).toDouble();
    final double ah = (s['h'] as num).toDouble();
    final List<Widget> dots = [];
    for (int c = 0; c < cols && c < _studentRows.length; c++) {
      final r = _studentRows[c];
      if (r == null) continue;
      final left = ax * width + c * (aw * width) / cols;
      final top = ay * height + r * (ah * height) / rows;
      dots.add(Positioned(
        left: left + (aw * width) / cols * 0.35,
        top: top + (ah * height) / rows * 0.15,
        width: (aw * width) / cols * 0.3,
        height: (ah * height) / rows * 0.7,
        child: Container(
          decoration: BoxDecoration(color: Colors.black.withOpacity(0.7), borderRadius: BorderRadius.circular(99)),
        ),
      ));
    }
    return IgnorePointer(child: Stack(children: dots));
  }

  Widget _buildNameOverlay(Map<String, Object?> tpl, double width, double height) {
    final nm = tpl['student_name'] as Map<String, Object?>?;
    if (nm == null || _studentName.isEmpty) return const SizedBox.shrink();
    final s = _applyAdj('student_name', nm);
    final double ax = (s['x'] as num).toDouble();
    final double ay = (s['y'] as num).toDouble();
    final double aw = (s['w'] as num).toDouble();
    final double ah = (s['h'] as num).toDouble();
    return Positioned(
      left: ax * width,
      top: ay * height,
      width: aw * width,
      height: ah * height,
      child: IgnorePointer(
        child: Container(
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: Colors.indigo.withOpacity(0.6), width: 1.5),
          ),
          child: Text(
            _studentName,
            style: const TextStyle(
              color: Colors.indigo,
              fontWeight: FontWeight.w600,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }

  Map<String, Object?> _currentOverride(Map<String, Object?> base) {
    final overrides = <String, Object?>{};
    Map<String, Object?> apply(String key, Map<String, Object?> area) {
      final adj = _adj[key] ?? [0, 0, 0, 0];
      return {
        'x': ((area['x'] as num).toDouble() + adj[0]),
        'y': ((area['y'] as num).toDouble() + adj[1]),
        'w': ((area['w'] as num).toDouble() + adj[2]).clamp(0.05, 1.0),
        'h': ((area['h'] as num).toDouble() + adj[3]).clamp(0.05, 1.0),
      };
    }
    final sn = (base['student_number'] as Map<String, Object?>?);
    if (sn != null) {
      overrides['student_number'] = apply('student_number', sn);
    }
    final answers = base['answers'] as Map<String, Object?>?;
    if (answers != null) {
      final left = answers['left'] as Map<String, Object?>?;
      final right = answers['right'] as Map<String, Object?>?;
      overrides['answers'] = {
        'left': left == null ? null : apply('answers.left', left),
        'right': right == null ? null : apply('answers.right', right),
        'choices': answers['choices'],
        'total': answers['total'],
        'leftRows': (left?['rows']) ?? 10,
      };
    }
    final nm = base['student_name'] as Map<String, Object?>?;
    if (nm != null) {
      overrides['student_name'] = apply('student_name', nm);
    }
    return overrides;
  }

  Map<String, Object?> _applyAdj(String key, Map<String, Object?> area) {
    final adj = _adj[key] ?? [0, 0, 0, 0];
    return {
      'x': ((area['x'] as num).toDouble() + adj[0]),
      'y': ((area['y'] as num).toDouble() + adj[1]),
      'w': ((area['w'] as num).toDouble() + adj[2]).clamp(0.05, 1.0),
      'h': ((area['h'] as num).toDouble() + adj[3]).clamp(0.05, 1.0),
      if (area.containsKey('rows')) 'rows': area['rows'],
    };
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});
  final Color color;
  final String label;
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 18, height: 12, color: color),
        const SizedBox(width: 6),
        Text(label),
      ],
    );
  }
}

class _Controls extends StatelessWidget {
  const _Controls({
    required this.activeArea,
    required this.onAreaChanged,
    required this.values,
    required this.onChange,
    required this.onReset,
    required this.onSave,
    required this.onClear,
  });
  final String activeArea;
  final void Function(String) onAreaChanged;
  final Map<String, List<double>> values;
  final void Function(String, int, double) onChange; // k, index: 0=dx,1=dy,2=dw,3=dh
  final void Function(String) onReset;
  final VoidCallback onSave;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    // final areas = ['student_number', 'answers.left', 'answers.right'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            const Text('Bölge:'),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'student_number', label: Text('Numara')),
                ButtonSegment(value: 'answers.left', label: Text('Sol')),
                ButtonSegment(value: 'answers.right', label: Text('Sağ')),
                ButtonSegment(value: 'student_name', label: Text('İsim')),
              ],
              selected: {activeArea},
              onSelectionChanged: (s) => onAreaChanged(s.first),
            ),
          ],
        ),
        const SizedBox(height: 8),
        _row(context, 'dx', 0, -0.002, 0.002),
        _row(context, 'dy', 1, -0.002, 0.002),
        _row(context, 'dw', 2, -0.002, 0.002),
        _row(context, 'dh', 3, -0.002, 0.002),
        const SizedBox(height: 8),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              FilledButton.tonal(onPressed: onSave, child: const Text('Bu ayarları kaydet')),
              const SizedBox(width: 8),
              OutlinedButton(onPressed: onClear, child: const Text('Sıfırla')),
              const SizedBox(width: 8),
              Text(_format(values[activeArea]!)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _row(BuildContext context, String label, int idx, double minus, double plus) {
    final v = values[activeArea]![idx];
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(width: 28, child: Text(label)),
        IconButton(onPressed: () => onChange(activeArea, idx, minus), icon: const Icon(Icons.remove)),
        Text(v.toStringAsFixed(3)),
        IconButton(onPressed: () => onChange(activeArea, idx, plus), icon: const Icon(Icons.add)),
      ],
    );
  }

  String _format(List<double> v) => 'dx:${v[0].toStringAsFixed(3)} dy:${v[1].toStringAsFixed(3)} dw:${v[2].toStringAsFixed(3)} dh:${v[3].toStringAsFixed(3)}';
}


