import 'dart:convert';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/foundation.dart';

/// Resultado de la extracción de una transacción mediante IA.
class AITransactionResult {
  final String type; // "expense" | "income"
  final int amountCents;
  final String currency; // "HNL" | "USD"
  final String categoryName;
  final String? contextName;
  final String date; // "YYYY-MM-DD"
  final String note;

  const AITransactionResult({
    required this.type,
    required this.amountCents,
    required this.currency,
    required this.categoryName,
    this.contextName,
    required this.date,
    required this.note,
  });

  factory AITransactionResult.fromJson(Map<String, dynamic> json) {
    return AITransactionResult(
      type: (json['type'] as String?) ?? 'expense',
      amountCents: (json['amountCents'] as num?)?.toInt() ?? 0,
      currency: (json['currency'] as String?) ?? 'HNL',
      categoryName: (json['categoryName'] as String?) ?? '',
      contextName: json['contextName'] as String?,
      date: (json['date'] as String?) ?? '',
      note: (json['note'] as String?) ?? '',
    );
  }
}

/// Servicio de IA que usa Firebase AI Logic (Gemini) para extraer transacciones
/// desde lenguaje natural.
class AIService {
  AIService._();
  static final AIService instance = AIService._();

  GenerativeModel? _cachedModel;
  GenerativeModel get _model => _cachedModel ??= FirebaseAI.googleAI()
      .generativeModel(model: 'gemini-2.5-flash');

  /// Instrucción de sistema para Gemini según Arquitectura_Firebase.md §8.
  static const _systemInstruction = '''
Eres un extractor de transacciones financieras. Recibes una frase en español y respondes **solo con JSON válido**, sin texto extra ni marcas de código, con exactamente estos campos:
- type: "expense" o "income"
- amountCents: entero en centavos (ej. 25000 para L 250.00)
- currency: "HNL" por defecto (o "USD" si se menciona)
- categoryName: una de las categorías enviadas
- contextName: uno de los contextos enviados, o null si no aplica
- date: "YYYY-MM-DD", hoy si no se menciona otra fecha
- note: texto corto

Si no puedes determinar el monto, responde {"error":"monto"}.
''';

  /// Envía la frase a Gemini y retorna el resultado parseado, o null si hay error.
  Future<AITransactionResult?> extractTransaction({
    required String phrase,
    required List<String> categoryNames,
    required List<String> contextNames,
    required String todayKey,
  }) async {
    try {
      final prompt = '''
$_systemInstruction

Categorías disponibles: ${categoryNames.join(', ')}
Contextos disponibles: ${contextNames.join(', ')}
Fecha de hoy: $todayKey

Frase del usuario: "$phrase"
''';

      final response = await _model.generateContent([
        Content.text(prompt),
      ]);

      final text = response.text?.trim() ?? '';
      return parseResponseText(text);
    } catch (e) {
      if (kDebugMode) {
        print('AIService error: $e');
      }
      return null;
    }
  }

  /// Parsea y valida la respuesta JSON devuelta por Gemini.
  static AITransactionResult? parseResponseText(String text) {
    final jsonText = _extractJson(text);
    if (jsonText == null) return null;

    final dynamic decoded;
    try {
      decoded = jsonDecode(jsonText);
    } catch (_) {
      return null;
    }
    if (decoded is! Map<String, dynamic>) return null;

    // Si Gemini respondió con error explícito
    if (decoded.containsKey('error')) return null;

    final result = AITransactionResult.fromJson(decoded);
    if (result.amountCents <= 0) return null;
    if (result.type != 'expense' && result.type != 'income') return null;
    return result;
  }

  /// Extrae el primer objeto JSON válido de una cadena (ignora texto alrededor).
  static String? _extractJson(String text) {
    final start = text.indexOf('{');
    final end = text.lastIndexOf('}');
    if (start == -1 || end == -1 || end <= start) return null;
    return text.substring(start, end + 1);
  }
}