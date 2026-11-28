import 'dart:io';

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import '../utils/date_keys.dart';
import 'ai_service.dart';

/// Resultado estructurado del OCR de un recibo.
class OcrReceiptResult {
  final int amountCents;
  final String currency;
  final String merchant;
  final String dateKey;
  final String rawText;

  const OcrReceiptResult({
    required this.amountCents,
    required this.currency,
    required this.merchant,
    required this.dateKey,
    required this.rawText,
  });

  AITransactionResult toAITransactionResult() {
    return AITransactionResult(
      type: 'expense',
      amountCents: amountCents,
      currency: currency,
      categoryName: '',
      contextName: null,
      date: dateKey,
      note: merchant,
    );
  }
}

/// Servicio de OCR en dispositivo usando Google ML Kit Text Recognition.
class OcrService {
  OcrService._();
  static final OcrService instance = OcrService._();

  /// Extrae texto de una imagen y parsea monto total, comercio y fecha.
  Future<OcrReceiptResult> scanReceipt(File imageFile) async {
    final inputImage = InputImage.fromFilePath(imageFile.path);
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final recognized = await recognizer.processImage(inputImage);
      return parseReceiptText(recognized.text);
    } finally {
      await recognizer.close();
    }
  }

  /// Parsea texto crudo de un recibo (función pura para pruebas unitarias).
  static OcrReceiptResult parseReceiptText(
    String rawText, {
    String? todayKey,
  }) {
    final lines = rawText
        .split(RegExp(r'\r?\n'))
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    final currency = _detectCurrency(rawText);
    final amountCents = _extractTotalCents(lines);
    final dateKey = _extractDateKey(rawText) ?? todayKey ?? DateKeys.todayKey();
    final merchant = _extractMerchant(lines);

    return OcrReceiptResult(
      amountCents: amountCents,
      currency: currency,
      merchant: merchant,
      dateKey: dateKey,
      rawText: rawText,
    );
  }

  static String _detectCurrency(String text) {
    final upper = text.toUpperCase();
    if (upper.contains('USD') ||
        upper.contains('US\$') ||
        (text.contains('\$') && !upper.contains('LPS'))) {
      return 'USD';
    }
    return 'HNL';
  }

  static int _extractTotalCents(List<String> lines) {
    int maxTotalLine = 0;
    for (final line in lines) {
      final lower = line.toLowerCase();
      final isTotal = lower.contains('total') &&
          !lower.contains('subtotal') &&
          !lower.contains('sub-total') &&
          !lower.contains('sub total');
      if (isTotal) {
        for (final cents in _extractAmountsFromLine(line)) {
          if (cents > maxTotalLine) maxTotalLine = cents;
        }
      }
    }
    if (maxTotalLine > 0) return maxTotalLine;

    // Fallback: cualquier línea con "total", "pagar" o "importe"
    int maxFallbackKeyword = 0;
    for (final line in lines) {
      final lower = line.toLowerCase();
      if (lower.contains('total') ||
          lower.contains('pagar') ||
          lower.contains('importe')) {
        for (final cents in _extractAmountsFromLine(line)) {
          if (cents > maxFallbackKeyword) maxFallbackKeyword = cents;
        }
      }
    }
    if (maxFallbackKeyword > 0) return maxFallbackKeyword;

    // Último recurso: el mayor monto decimal encontrado en el recibo
    int maxOverall = 0;
    for (final line in lines) {
      for (final cents in _extractAmountsFromLine(line, requireDecimals: true)) {
        if (cents > maxOverall) maxOverall = cents;
      }
    }
    return maxOverall;
  }

  static List<int> _extractAmountsFromLine(
    String line, {
    bool requireDecimals = false,
  }) {
    final regex = requireDecimals
        ? RegExp(r'\d{1,3}(?:,\d{3})*\.\d{2}|\d+[.,]\d{2}')
        : RegExp(r'\d{1,3}(?:,\d{3})*(?:\.\d{1,2})?|\d+(?:[.,]\d{1,2})?');

    final results = <int>[];
    for (final match in regex.allMatches(line)) {
      var token = match.group(0) ?? '';
      if (token.isEmpty) continue;
      // Normalizar separador decimal cuando usa coma sin miles (ej. "250,50")
      if (token.contains(',') && !token.contains('.')) {
        final parts = token.split(',');
        if (parts.length == 2 && parts[1].length <= 2) {
          token = '${parts[0]}.${parts[1]}';
        } else {
          token = token.replaceAll(',', '');
        }
      } else {
        token = token.replaceAll(',', '');
      }
      final val = double.tryParse(token);
      if (val != null && val > 0 && val < 10000000) {
        results.add((val * 100).round());
      }
    }
    return results;
  }

  static String? _extractDateKey(String text) {
    // Formato YYYY-MM-DD o YYYY/MM/DD
    final isoMatch = RegExp(r'\b(20\d{2})[-/](\d{1,2})[-/](\d{1,2})\b').firstMatch(text);
    if (isoMatch != null) {
      final y = int.tryParse(isoMatch.group(1)!);
      final m = int.tryParse(isoMatch.group(2)!);
      final d = int.tryParse(isoMatch.group(3)!);
      if (y != null && m != null && d != null && m >= 1 && m <= 12 && d >= 1 && d <= 31) {
        return '${y.toString().padLeft(4, '0')}-${m.toString().padLeft(2, '0')}-${d.toString().padLeft(2, '0')}';
      }
    }

    // Formato DD/MM/YYYY o DD-MM-YYYY o DD/MM/YY
    final dmyMatch = RegExp(r'\b(\d{1,2})[-/](\d{1,2})[-/](\d{2,4})\b').firstMatch(text);
    if (dmyMatch != null) {
      final d = int.tryParse(dmyMatch.group(1)!);
      final m = int.tryParse(dmyMatch.group(2)!);
      var y = int.tryParse(dmyMatch.group(3)!);
      if (y != null && y < 100) y += 2000;
      if (y != null && m != null && d != null && m >= 1 && m <= 12 && d >= 1 && d <= 31) {
        return '${y.toString().padLeft(4, '0')}-${m.toString().padLeft(2, '0')}-${d.toString().padLeft(2, '0')}';
      }
    }
    return null;
  }

  static String _extractMerchant(List<String> lines) {
    const ignoredHeaders = {
      'FACTURA',
      'RECIBO',
      'TICKET',
      'COMPROBANTE',
      'COPIA',
      'ORIGINAL',
    };
    for (final line in lines.take(6)) {
      final upper = line.toUpperCase();
      if (ignoredHeaders.contains(upper)) continue;
      if (upper.startsWith('RTN') ||
          upper.startsWith('CAI') ||
          upper.startsWith('FECHA') ||
          upper.startsWith('TEL')) {
        continue;
      }
      final hasLetters = RegExp(r'[A-Za-zÁÉÍÓÚáéíóúÑñ]{3,}').hasMatch(line);
      if (hasLetters) return line;
    }
    return 'Recibo escaneado';
  }
}
