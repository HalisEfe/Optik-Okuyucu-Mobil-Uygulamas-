import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart' show rootBundle;
import 'package:image/image.dart' as img;
import 'package:optik_okuyucu_son/services/storage_service.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

class OmrService {
  OmrService._();
  static final OmrService instance = OmrService._();

  Map<String, Object?>? _template;
  Map<String, Object?>? _merged;

  Future<Map<String, Object?>> loadTemplate() async {
    if (_merged != null) return _merged!;
    if (_template == null) {
      final jsonStr = await rootBundle.loadString('assets/templates/omr_template.json');
      _template = jsonDecode(jsonStr) as Map<String, Object?>;
    }
    final override = await StorageService.instance.readJson('omr_template_override');
    _merged = _template!;
    if (override != null) {
      _merged = _deepMerge(_template!, override);
    }
    return _merged!;
  }

  Future<void> saveTemplateOverride(Map<String, Object?> override) async {
    await StorageService.instance.saveJson('omr_template_override', override);
    _merged = null; // force reload next time
  }

  Future<void> clearTemplateOverride() async {
    await StorageService.instance.saveJson('omr_template_override', <String, Object?>{});
    _merged = null;
  }

  Map<String, Object?> _deepMerge(Map<String, Object?> base, Map<String, Object?> override) {
    final result = <String, Object?>{};
    for (final entry in base.entries) {
      result[entry.key] = entry.value;
    }
    for (final entry in override.entries) {
      final key = entry.key;
      final oVal = entry.value;
      final bVal = result[key];
      if (oVal is Map && bVal is Map) {
        result[key] = _deepMerge(bVal.cast<String, Object?>(), oVal.cast<String, Object?>());
      } else {
        result[key] = oVal;
      }
    }
    return result;
  }

  Future<img.Image> loadImageFromFile(File file) async {
    final bytes = await file.readAsBytes();
    final decoded = img.decodeImage(bytes);
    if (decoded == null) {
      throw Exception('Görsel okunamadı');
    }
    return decoded;
  }

  Future<Map<String, Object?>> processOmr(img.Image image) async {
    final template = await loadTemplate();
    final img.Image workingImage = image;
    final answers = template['answers'] as Map<String, Object?>;
    final List<String> choices = (answers['choices'] as List).cast<String>();
    final Map<String, Object?>? left = answers['left'] as Map<String, Object?>?;
    final Map<String, Object?>? right = answers['right'] as Map<String, Object?>?;
    final int leftRows = (left?['rows'] as num?)?.toInt() ?? 10;
    final int total = (answers['total'] as num?)?.toInt() ?? 20;

    final answersParams = answers['params'] as Map<String, Object?>? ?? const {};
    final tplParams = template['params'] as Map<String, Object?>? ?? const {};
    final double minFill = ((answersParams['minFill'] ?? tplParams['minFill'] ?? 20) as num).toDouble();
    final double minDelta = ((answersParams['minDelta'] ?? tplParams['minDelta'] ?? 8) as num).toDouble();
    final double innerRatio = ((answersParams['innerRatio'] ?? tplParams['innerRatio'] ?? 0.6) as num).toDouble();

    List<String?> computeArea(Map<String, Object?> area, int rows) {
      final double ax = (area['x'] as num).toDouble() * workingImage.width;
      final double ay = (area['y'] as num).toDouble() * workingImage.height;
      final double aw = (area['w'] as num).toDouble() * workingImage.width;
      final double ah = (area['h'] as num).toDouble() * workingImage.height;
      final double rowHeight = ah / rows;
      final double colWidth = aw / choices.length;

      final List<String?> result = List<String?>.filled(rows, null);

      for (int r = 0; r < rows; r++) {
        final double cy = ay + r * rowHeight;
        final List<double> fills = <double>[];
        for (int c = 0; c < choices.length; c++) {
          final double cx = ax + c * colWidth;
          final rectX = (cx + (1 - innerRatio) * 0.5 * colWidth).toInt();
          final rectY = (cy + (1 - innerRatio) * 0.5 * rowHeight).toInt();
          final rectW = (colWidth * innerRatio).toInt().clamp(1, image.width);
          final rectH = (rowHeight * innerRatio).toInt().clamp(1, image.height);
          double sum = 0;
          int count = 0;
          final stepX = (rectW / 10).ceil().clamp(1, rectW);
          final stepY = (rectH / 10).ceil().clamp(1, rectH);
          for (int yy = rectY; yy < rectY + rectH; yy += stepY) {
            for (int xx = rectX; xx < rectX + rectW; xx += stepX) {
              final px = workingImage.getPixel(xx, yy);
              final double rC = px.r.toDouble();
              final double gC = px.g.toDouble();
              final double bC = px.b.toDouble();
              final double gray = 0.299 * rC + 0.587 * gC + 0.114 * bC;
              final darkness = 255.0 - gray; // darker => larger
              sum += darkness;
              count++;
            }
          }
          fills.add(count == 0 ? 0.0 : sum / count);
        }
        int bestIdx = 0;
        double best = -1e9;
        double second = -1e9;
        for (int i = 0; i < fills.length; i++) {
          final v = fills[i];
          if (v > best) {
            second = best;
            best = v;
            bestIdx = i;
          } else if (v > second) {
            second = v;
          }
        }
        final bool confident = best >= minFill && (best - second) >= minDelta;
        result[r] = confident ? choices[bestIdx] : null;
      }
      return result;
    }

    final List<String?> leftSel = left != null ? computeArea(left, leftRows) : <String?>[];
    final List<String?> rightSel = right != null
        ? computeArea(right, (answers['leftRows'] as num?)?.toInt() ?? (total - leftRows))
        : <String?>[];

    final selections = <String?>[...leftSel, ...rightSel];
    if (selections.length > total) {
      selections.removeRange(total, selections.length);
    }

    final snData = _readStudentNumberData(workingImage, template);
    final name = await _readNameText(workingImage, template);

    return <String, Object?>{
      'studentNumber': snData['text'],
      'studentRows': snData['rows'],
      'studentName': name,
      'bookletType': 'A',
      'selections': selections,
    };
  }

  Future<String> readNameFromImage(img.Image image, Map<String, Object?> template) async {
    // Expose name reading for preview re-scan with adjusted template
    return _readNameText(image, template);
  }

  Map<String, Object?> _readStudentNumberData(img.Image image, Map<String, Object?> tpl) {
    final box = tpl['student_number'] as Map<String, Object?>?;
    if (box == null) return {'text': '', 'rows': <int?>[]};
    final cols = (box['columns'] as num?)?.toInt() ?? 10;
    final rows = (box['rows'] as num?)?.toInt() ?? 10;
    final digits = (box['digits'] as List?)?.cast<int>() ?? List<int>.generate(10, (i) => i);
    final rowToDigit = (box['row_to_digit'] as List?)?.cast<int>();
    final colToDigit = (box['col_to_digit'] as List?)?.cast<int>();
    final params = (box['params'] as Map<String, Object?>?) ?? const {};
    // Defaults for robust student number reading; can be overridden via template params
    final double minFill = ((params['minFill'] ?? 20) as num).toDouble();
    final double minDelta = ((params['minDelta'] ?? 8) as num).toDouble();
    final double innerRatio = ((params['innerRatio'] ?? 0.7) as num).toDouble();
    final double zMin = ((params['zMin'] ?? 1.3) as num).toDouble();
    final double deltaZMin = ((params['deltaZMin'] ?? 0.7) as num).toDouble();
    final double ratioMin = ((params['ratioMin'] ?? 1.18) as num).toDouble();
    final int sampleSteps = ((params['sampleSteps'] ?? 20) as num).toInt().clamp(6, 32);

    final double x = (box['x'] as num).toDouble() * image.width;
    final double y = (box['y'] as num).toDouble() * image.height;
    final double w = (box['w'] as num).toDouble() * image.width;
    final double h = (box['h'] as num).toDouble() * image.height;
    final double colWidth = w / cols;
    final double rowHeight = h / rows;

    // Helper to sample average darkness in a rectangular region
    double sampleAvg(int rx, int ry, int rw, int rh) {
      double sum = 0;
      int count = 0;
      final stepX = (rw / sampleSteps).ceil().clamp(1, rw);
      final stepY = (rh / sampleSteps).ceil().clamp(1, rh);
      for (int yy = ry; yy < ry + rh; yy += stepY) {
        for (int xx = rx; xx < rx + rw; xx += stepX) {
          final px = image.getPixel(xx, yy);
          final double rC = px.r.toDouble();
          final double gC = px.g.toDouble();
          final double bC = px.b.toDouble();
          final double gray = 0.299 * rC + 0.587 * gC + 0.114 * bC;
          final double darkness = 255.0 - gray;
          sum += darkness;
          count++;
        }
      }
      return count == 0 ? 0.0 : sum / count;
    }

    // Pass A: choose a row for each column (vertical digits)
    final List<String?> digitCharsCol = List<String?>.filled(cols, null);
    final List<int?> chosenRows = List<int?>.filled(cols, null);
    int confidentCountCol = 0;
    for (int c = 0; c < cols; c++) {
      final List<double> rowVals = <double>[];
      for (int r = 0; r < rows; r++) {
        final rectX = (x + c * colWidth + (1 - innerRatio) * 0.5 * colWidth).toInt();
        final rectY = (y + r * rowHeight + (1 - innerRatio) * 0.5 * rowHeight).toInt();
        final rectW = (colWidth * innerRatio).toInt().clamp(1, image.width);
        final rectH = (rowHeight * innerRatio).toInt().clamp(1, image.height);
        rowVals.add(sampleAvg(rectX, rectY, rectW, rectH));
      }
      double bestZ = -1e9, secondZ = -1e9;
      int bestRow = -1;
      double best = -1e9, second = -1e9;
      if (rowVals.isNotEmpty) {
        final sorted = List<double>.from(rowVals)..sort();
        final double median = sorted.length.isOdd
            ? sorted[sorted.length >> 1]
            : 0.5 * (sorted[(sorted.length >> 1) - 1] + sorted[sorted.length >> 1]);
        final List<double> absDev = rowVals.map((v) => (v - median).abs()).toList()..sort();
        final double mad = absDev.isEmpty
            ? 0.0
            : (absDev.length.isOdd
                ? absDev[absDev.length >> 1]
                : 0.5 * (absDev[(absDev.length >> 1) - 1] + absDev[absDev.length >> 1]));
        final double scale = (1.4826 * (mad <= 1e-6 ? 1.0 : mad));
        for (int i = 0; i < rowVals.length; i++) {
          final double z = scale > 0 ? ((rowVals[i] - median) / scale) : (rowVals[i] - median);
          if (z > bestZ) {
            secondZ = bestZ;
            bestZ = z;
            bestRow = i;
          } else if (z > secondZ) {
            secondZ = z;
          }
        }
        best = rowVals[bestRow];
        second = rowVals.where((v) => v != best).fold<double>(-1e9, (p, v) => v > p ? v : p);
      }
      final double ratio = (second <= 0.0) ? double.infinity : (best / second);
      final bool confident = bestRow >= 0 && (
        (bestZ >= zMin && (bestZ - secondZ) >= deltaZMin) ||
        (best >= minFill && (best - second) >= minDelta) ||
        (best >= minFill && ratio >= ratioMin)
      );
      int digitIndex = bestRow;
      if (rowToDigit != null && digitIndex >= 0 && digitIndex < rowToDigit.length) {
        digitIndex = rowToDigit[digitIndex];
      }
      final int digit = (digitIndex < 0) ? 0 : (digitIndex < digits.length ? digits[digitIndex] : digits.first);
      chosenRows[c] = confident ? bestRow : null;
      digitCharsCol[c] = confident ? digit.toString() : null;
      if (confident) confidentCountCol++;
    }
    int lastMarkedCol = -1;
    for (int i = digitCharsCol.length - 1; i >= 0; i--) {
      if (digitCharsCol[i] != null) { lastMarkedCol = i; break; }
    }
    final String textCol;
    if (lastMarkedCol >= 0) {
      final sb = StringBuffer();
      for (int i = 0; i <= lastMarkedCol; i++) {
        final ch = digitCharsCol[i];
        if (ch != null) sb.write(ch);
      }
      textCol = sb.toString();
    } else {
      textCol = '';
    }

    // Pass B: choose a column for each row (horizontal digits 0..9 left->right)
    final List<String?> digitCharsRow = List<String?>.filled(rows, null);
    final List<int?> chosenCols = List<int?>.filled(rows, null);
    int confidentCountRow = 0;
    for (int r = 0; r < rows; r++) {
      final List<double> colVals = <double>[];
      for (int c = 0; c < cols; c++) {
        final rectX = (x + c * colWidth + (1 - innerRatio) * 0.5 * colWidth).toInt();
        final rectY = (y + r * rowHeight + (1 - innerRatio) * 0.5 * rowHeight).toInt();
        final rectW = (colWidth * innerRatio).toInt().clamp(1, image.width);
        final rectH = (rowHeight * innerRatio).toInt().clamp(1, image.height);
        colVals.add(sampleAvg(rectX, rectY, rectW, rectH));
      }
      double bestZ = -1e9, secondZ = -1e9;
      int bestCol = -1;
      double best = -1e9, second = -1e9;
      if (colVals.isNotEmpty) {
        final sorted = List<double>.from(colVals)..sort();
        final double median = sorted.length.isOdd
            ? sorted[sorted.length >> 1]
            : 0.5 * (sorted[(sorted.length >> 1) - 1] + sorted[sorted.length >> 1]);
        final List<double> absDev = colVals.map((v) => (v - median).abs()).toList()..sort();
        final double mad = absDev.isEmpty
            ? 0.0
            : (absDev.length.isOdd
                ? absDev[absDev.length >> 1]
                : 0.5 * (absDev[(absDev.length >> 1) - 1] + absDev[absDev.length >> 1]));
        final double scale = (1.4826 * (mad <= 1e-6 ? 1.0 : mad));
        for (int i = 0; i < colVals.length; i++) {
          final double z = scale > 0 ? ((colVals[i] - median) / scale) : (colVals[i] - median);
          if (z > bestZ) {
            secondZ = bestZ;
            bestZ = z;
            bestCol = i;
          } else if (z > secondZ) {
            secondZ = z;
          }
        }
        best = colVals[bestCol];
        second = colVals.where((v) => v != best).fold<double>(-1e9, (p, v) => v > p ? v : p);
      }
      final double ratio = (second <= 0.0) ? double.infinity : (best / second);
      final bool confident = bestCol >= 0 && (
        (bestZ >= zMin && (bestZ - secondZ) >= deltaZMin) ||
        (best >= minFill && (best - second) >= minDelta) ||
        (best >= minFill && ratio >= ratioMin)
      );
      int digitIndex = bestCol;
      if (colToDigit != null && digitIndex >= 0 && digitIndex < colToDigit.length) {
        digitIndex = colToDigit[digitIndex];
      }
      final int digit = (digitIndex < 0) ? 0 : (digitIndex < digits.length ? digits[digitIndex] : digits.first);
      chosenCols[r] = confident ? bestCol : null;
      digitCharsRow[r] = confident ? digit.toString() : null;
      if (confident) confidentCountRow++;
    }
    final sbRow = StringBuffer();
    for (int r = 0; r < rows; r++) {
      final ch = digitCharsRow[r];
      if (ch != null) sbRow.write(ch);
    }
    final String textRow = sbRow.toString();

    // Decide orientation by confidence count, fallback to longer text
    final bool useRowOrientation = (confidentCountRow > confidentCountCol) ||
        (confidentCountRow == confidentCountCol && textRow.length >= textCol.length);

    if (useRowOrientation) {
      return {
        'text': textRow,
        'rows': <int?>[],
        'cols': chosenCols,
        'orientation': 'row_digits',
      };
    } else {
      return {
        'text': textCol,
        'rows': chosenRows,
        'cols': <int?>[],
        'orientation': 'col_digits',
      };
    }
  }

  Future<String> _readNameText(img.Image image, Map<String, Object?> tpl) async {
    final box = tpl['student_name'] as Map<String, Object?>?;
    if (box == null) return '';
    // On desktop (Windows/Linux/Mac), MLKit may not be available. Guard via Platform check.
    try {
      if (!(Platform.isAndroid || Platform.isIOS)) {
        return '';
      }
    } catch (_) {
      // Platform not available in some contexts, continue best-effort
    }
    final double x = (box['x'] as num).toDouble() * image.width;
    final double y = (box['y'] as num).toDouble() * image.height;
    final double w = (box['w'] as num).toDouble() * image.width;
    final double h = (box['h'] as num).toDouble() * image.height;
    // Crop region
    final int cx = x.clamp(0, image.width - 1).toInt();
    final int cy = y.clamp(0, image.height - 1).toInt();
    final int cw = w.clamp(1, image.width - cx).toInt();
    final int ch = h.clamp(1, image.height - cy).toInt();
    final cropped = img.copyCrop(image, x: cx, y: cy, width: cw, height: ch);
    // Encode to PNG in memory for MLKit
    final bytes = img.encodePng(cropped);
    final tempPath = '${Directory.systemTemp.path}/omr_name_${DateTime.now().millisecondsSinceEpoch}.png';
    final f = File(tempPath);
    await f.writeAsBytes(bytes, flush: true);
    final textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final inputImage = InputImage.fromFile(f);
      final recognizedText = await textRecognizer.processImage(inputImage);
      // Join lines and normalize spaces
      final lines = <String>[];
      for (final block in recognizedText.blocks) {
        for (final line in block.lines) {
          lines.add(line.text);
        }
      }
      final raw = lines.join(' ').trim();
      return raw.replaceAll(RegExp(r'\s+'), ' ');
    } catch (_) {
      return '';
    } finally {
      await textRecognizer.close();
      try { await f.delete(); } catch (_) {}
    }
  }
}


