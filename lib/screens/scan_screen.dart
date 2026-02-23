import 'dart:io';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:optik_okuyucu_son/services/omr_service.dart';
import 'package:optik_okuyucu_son/services/storage_service.dart';
import 'package:optik_okuyucu_son/utils/list_extensions.dart';
import 'package:optik_okuyucu_son/screens/reading_preview_screen.dart';
import 'package:lottie/lottie.dart';
import 'package:optik_okuyucu_son/config/animations.dart';
import 'package:optik_okuyucu_son/widgets/animated_scan_badge.dart';

class ScanScreen extends StatefulWidget {
  
  const ScanScreen({super.key});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> with SingleTickerProviderStateMixin {
  final ImagePicker _picker = ImagePicker();
  File? _imageFile;
  String? _parsedStudent;
  String? _parsedName;
  String? _parsedBooklet;
  List<String?> _selections = const [];
  List<Map<String, Object?>> _answerKeys = const [];
  int? _selectedKeyIndex;
  bool _isProcessing = false;
  late final AnimationController _scanCtrl;

  @override
  void initState() {
    super.initState();
    _loadAnswerKeys();
    _scanCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat();
  }

  Future<void> _loadAnswerKeys() async {
    final list = await StorageService.instance.readStringList(StorageKeys.answerKeysList);
    final parsed = <Map<String, Object?>>[];
    for (final s in list) {
      try {
        final m = (jsonDecode(s) as Map).cast<String, Object?>();
        parsed.add(m);
      } catch (_) {}
    }
    setState(() {
      _answerKeys = parsed;
      if (_answerKeys.isNotEmpty) {
        _selectedKeyIndex = 0;
      }
    });
  }

  @override
  void dispose() {
    _scanCtrl.dispose();
    super.dispose();
  }

  Future<void> _pick(ImageSource source) async {
    final x = await _picker.pickImage(source: source, imageQuality: 95);
    if (x == null) return;
    final file = File(x.path);
    setState(() => _imageFile = file);

    // Parse first so we can visualize selections in preview
    setState(() => _isProcessing = true);
    try {
      final image = await OmrService.instance.loadImageFromFile(file);
      final parsed = await OmrService.instance.processOmr(image);
      setState(() {
        _parsedStudent = parsed['studentNumber'] as String?;
        _parsedName = parsed['studentName'] as String?;
        _parsedBooklet = parsed['bookletType'] as String?;
        _selections = (parsed['selections'] as List).cast<String?>();
      });
      // Navigate to reading preview (visualize overlays and selections)
      if (mounted) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => ReadingPreviewScreen(
              imageFilePath: file.path,
              selections: _selections,
            ),
            settings: RouteSettings(arguments: parsed),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Okuma sırasında hata oluştu')),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _saveResult() async {
    if (_parsedStudent == null || _selections.isEmpty) return;
    // Load answer key
    final key = await StorageService.instance.readJson(StorageKeys.answerKey);
    final answers = key?['answers'] as Map<String, dynamic>?;
    final count = (key?['count'] as int?) ?? _selections.length;
    final booklet = _parsedBooklet ?? (key?['booklets'] as List?)?.firstOrDefault('A');
    final keyForBooklet = answers?[booklet] as List?;

    int correct = 0, wrong = 0, empty = 0;
    for (int i = 0; i < count && i < _selections.length; i++) {
      final sel = _selections[i];
      final ans = keyForBooklet != null && i < keyForBooklet.length ? keyForBooklet[i] as String? : null;
      if (sel == null) {
        empty++;
      } else if (ans != null && sel == ans) {
        correct++;
      } else if (ans == null) {
        // no key specified
        empty++;
      } else {
        wrong++;
      }
    }

    final record = {
      'studentNumber': _parsedStudent,
      'studentName': _parsedName,
      'bookletType': booklet,
      'correct': correct,
      'wrong': wrong,
      'empty': empty,
      'selections': _selections,
      'keyAnswers': keyForBooklet?.cast<String?>(),
      'time': DateTime.now().toIso8601String(),
    };
    final list = await StorageService.instance.readStringList(StorageKeys.results);
    list.add(jsonEncode(record));
    await StorageService.instance.saveStringList(StorageKeys.results, list);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Sonuç kaydedildi')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<int>(
                  value: _selectedKeyIndex,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Cevap Anahtarı Seç',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (int i = 0; i < _answerKeys.length; i++)
                      DropdownMenuItem<int>(
                        value: i,
                        child: Text(((_answerKeys[i]['name'] as String?)?.isNotEmpty ?? false)
                            ? (_answerKeys[i]['name'] as String)
                            : ((_answerKeys[i]['savedAt'] as String?) ?? 'Anahtar ${i + 1}')),
                      ),
                  ],
                  onChanged: (i) async {
                    setState(() => _selectedKeyIndex = i);
                    if (i != null) {
                      await StorageService.instance.saveJson(StorageKeys.answerKey, _answerKeys[i]);
                    }
                  },
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: 'Anahtarları yenile',
                onPressed: _loadAnswerKeys,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _imageFile == null
                      ? Column(
                          children: const [
                            AnimatedScanBadge(size: 180),
                            SizedBox(height: 8),
                            Text('Taramaya hazır', style: TextStyle(fontWeight: FontWeight.w600)),
                          ],
                        )
                      : Hero(
                          tag: 'scan-image',
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.file(_imageFile!, height: 220, fit: BoxFit.cover),
                          ),
                        ),
                  const SizedBox(height: 12),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    child: _parsedStudent == null
                        ? const Text('Optik formu kameradan çek veya galeriden seç')
                        : Column(
                            key: const ValueKey('parsed'),
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Öğrenci No: ${_parsedStudent!}', style: const TextStyle(fontWeight: FontWeight.w600)),
                              if (_parsedName != null && _parsedName!.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Text('İsim: ${_parsedName!}'),
                                ),
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text('Kitapçık: ${_parsedBooklet ?? '-'}'),
                              ),
                            ],
                          ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: () => _pick(ImageSource.camera),
                  icon: const Icon(Icons.camera_alt_outlined),
                  label: const Text('Kamera'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: () => _pick(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_outlined),
                  label: const Text('Galeri'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_parsedStudent != null)
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _saveResult,
                icon: const Icon(Icons.save_outlined),
                label: const Text('Sonucu Kaydet'),
              ),
            ),
        ],
      ),
    ),
        if (_isProcessing)
          Positioned.fill(
            child: Container(
              color: Colors.black.withOpacity(0.35),
              child: Center(
                child: SizedBox(
                  width: 280,
                  height: 220,
                  child: Stack(
                    children: [
                      // frame
                      Positioned.fill(
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.white70, width: 2),
                          ),
                        ),
                      ),
                      // moving scan line
                      AnimatedBuilder(
                        animation: _scanCtrl,
                        builder: (context, child) {
                          final y = (_scanCtrl.value) * (220 - 4);
                          return Positioned(
                            left: 0,
                            right: 0,
                            top: y,
                            child: Container(
                              height: 4,
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [Color(0x5522FF88), Color(0xFF22FF88), Color(0x5522FF88)],
                                  begin: Alignment.centerLeft,
                                  end: Alignment.centerRight,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                      // label
                      Align(
                        alignment: Alignment.bottomCenter,
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(color: Colors.black87, borderRadius: BorderRadius.circular(999)),
                            child: const Text('Optik okuma yapılıyor...', style: TextStyle(color: Colors.white)),
                          ),
                        ),
                      ),
                      // center lottie
                      Center(
                        child: Lottie.network(AppAnimations.scanningOverlay, height: 120, errorBuilder: (c, e, s) => Lottie.network(AppAnimations.scanningOverlayFallback, height: 120)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}


