import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../theme/app_colors.dart';

class SubscriptionBrand {
  final String id;
  final String name;
  final String shortLabel;
  final Color color;
  final IconData icon;
  final List<String> keywords;

  const SubscriptionBrand({
    required this.id,
    required this.name,
    required this.shortLabel,
    required this.color,
    required this.icon,
    required this.keywords,
  });

  factory SubscriptionBrand.fromJson(Map<String, dynamic> json) {
    final hex = (json['colorHex'] as String? ?? '#F59E0B').replaceFirst('#', '');
    final colorValue = int.tryParse('FF$hex', radix: 16) ?? 0xFFF59E0B;
    return SubscriptionBrand(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      shortLabel: json['shortLabel'] as String? ?? '?',
      color: Color(colorValue),
      icon: _parseIcon(json['icon'] as String?),
      keywords: List<String>.from(json['keywords'] as List? ?? const []),
    );
  }

  static IconData _parseIcon(String? iconName) {
    switch (iconName) {
      case 'film':
        return LucideIcons.film;
      case 'sparkles':
        return LucideIcons.sparkles;
      case 'music':
        return LucideIcons.music;
      case 'play':
        return LucideIcons.play;
      case 'tv':
        return LucideIcons.tv;
      case 'clapperboard':
        return LucideIcons.clapperboard;
      case 'package':
        return LucideIcons.package;
      case 'cloud':
        return LucideIcons.cloud;
      case 'bot':
        return LucideIcons.bot;
      case 'gamepad':
      case 'gamepad2':
        return LucideIcons.gamepad2;
      case 'dumbbell':
        return LucideIcons.dumbbell;
      case 'wifi':
        return LucideIcons.wifi;
      case 'zap':
        return LucideIcons.zap;
      default:
        return LucideIcons.repeat;
    }
  }
}

/// Catálogo de marcas comunes de suscripciones cargado desde `assets/data/subscription_brands.json`.
class SubscriptionBrandCatalog {
  SubscriptionBrandCatalog._();

  static List<SubscriptionBrand> _brands = _fallbackBrands;
  static bool _loaded = false;

  static List<SubscriptionBrand> get brands => _brands;

  static Future<void> ensureLoaded() async {
    if (_loaded) return;
    try {
      final raw = await rootBundle.loadString(
        'assets/data/subscription_brands.json',
      );
      final list = jsonDecode(raw) as List<dynamic>;
      _brands = list
          .map((e) => SubscriptionBrand.fromJson(e as Map<String, dynamic>))
          .toList();
      _loaded = true;
    } catch (_) {
      _brands = _fallbackBrands;
    }
  }

  static SubscriptionBrand? match(String subscriptionName) {
    final lower = subscriptionName.trim().toLowerCase();
    if (lower.isEmpty) return null;
    for (final brand in _brands) {
      for (final kw in brand.keywords) {
        if (lower.contains(kw)) return brand;
      }
    }
    return null;
  }

  static const List<SubscriptionBrand> _fallbackBrands = [
    SubscriptionBrand(
      id: 'netflix',
      name: 'Netflix',
      shortLabel: 'N',
      color: Color(0xFFE50914),
      icon: LucideIcons.film,
      keywords: ['netflix'],
    ),
    SubscriptionBrand(
      id: 'crunchyroll',
      name: 'Crunchyroll',
      shortLabel: 'CR',
      color: Color(0xFFF47521),
      icon: LucideIcons.sparkles,
      keywords: ['crunchyroll', 'crunchy'],
    ),
    SubscriptionBrand(
      id: 'spotify',
      name: 'Spotify',
      shortLabel: 'S',
      color: Color(0xFF1DB954),
      icon: LucideIcons.music,
      keywords: ['spotify'],
    ),
    SubscriptionBrand(
      id: 'youtube',
      name: 'YouTube Premium',
      shortLabel: 'YT',
      color: Color(0xFFFF0000),
      icon: LucideIcons.play,
      keywords: ['youtube', 'yt premium'],
    ),
    SubscriptionBrand(
      id: 'disney',
      name: 'Disney+',
      shortLabel: 'D+',
      color: Color(0xFF113CCF),
      icon: LucideIcons.tv,
      keywords: ['disney', 'disney+'],
    ),
    SubscriptionBrand(
      id: 'max',
      name: 'Max',
      shortLabel: 'MAX',
      color: Color(0xFF002BE7),
      icon: LucideIcons.clapperboard,
      keywords: ['hbo', 'max'],
    ),
    SubscriptionBrand(
      id: 'prime',
      name: 'Amazon Prime',
      shortLabel: 'AP',
      color: Color(0xFF00A8E1),
      icon: LucideIcons.package,
      keywords: ['amazon', 'prime'],
    ),
    SubscriptionBrand(
      id: 'chatgpt',
      name: 'ChatGPT',
      shortLabel: 'AI',
      color: Color(0xFF10A37F),
      icon: LucideIcons.bot,
      keywords: ['chatgpt', 'openai', 'gpt', 'claude', 'gemini'],
    ),
    SubscriptionBrand(
      id: 'internet',
      name: 'Internet / Wi-Fi',
      shortLabel: 'NET',
      color: Color(0xFF3B82F6),
      icon: LucideIcons.wifi,
      keywords: ['internet', 'wifi', 'wi-fi', 'tigo', 'claro'],
    ),
  ];
}

/// Badge/logo visual para una suscripción según su marca (o iniciales si es personalizada).
class SubscriptionBrandAvatar extends StatelessWidget {
  const SubscriptionBrandAvatar({
    super.key,
    required this.name,
    this.active = true,
    this.size = 44,
  });

  final String name;
  final bool active;
  final double size;

  @override
  Widget build(BuildContext context) {
    final brand = SubscriptionBrandCatalog.match(name);
    final accent = brand?.color ?? AppColors.warning;
    final cleanName = name.trim();
    final fallbackLabel = cleanName.isNotEmpty
        ? cleanName
            .split(RegExp(r'\s+'))
            .take(2)
            .map((w) => w.isNotEmpty ? w[0].toUpperCase() : '')
            .join()
        : '?';

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: active
            ? accent.withValues(alpha: 0.16)
            : AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: active
              ? accent.withValues(alpha: 0.45)
              : AppColors.border,
        ),
      ),
      alignment: Alignment.center,
      child: brand != null
          ? Text(
              brand.shortLabel,
              style: GoogleFonts.inter(
                fontSize: brand.shortLabel.length >= 3 ? 11 : 14,
                fontWeight: FontWeight.w800,
                color: active ? accent : AppColors.textMuted,
                letterSpacing: -0.3,
              ),
            )
          : Text(
              fallbackLabel,
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: active ? accent : AppColors.textMuted,
              ),
            ),
    );
  }
}
