import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class LiquidTank extends StatefulWidget {
  const LiquidTank({
    super.key,
    required this.progress,
    this.size = 152,
    this.waterColor = AppColors.income,
  });

  final double progress;
  final double size;
  final Color waterColor;

  @override
  State<LiquidTank> createState() => _LiquidTankState();
}

class _LiquidTankState extends State<LiquidTank> with TickerProviderStateMixin {
  late final AnimationController _waves;
  late final AnimationController _level;
  late Animation<double> _progress;

  @override
  void initState() {
    super.initState();
    _waves = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
    _level = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _progress = AlwaysStoppedAnimation(
      widget.progress.clamp(0.0, 1.0).toDouble(),
    );
  }

  @override
  void didUpdateWidget(covariant LiquidTank oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.progress != widget.progress) {
      _progress = Tween<double>(
        begin: oldWidget.progress.clamp(0.0, 1.0).toDouble(),
        end: widget.progress.clamp(0.0, 1.0).toDouble(),
      ).animate(CurvedAnimation(parent: _level, curve: Curves.easeInOut));
      _level.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _waves.dispose();
    _level.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: widget.size,
      child: AnimatedBuilder(
        animation: Listenable.merge([_waves, _level]),
        builder: (context, _) {
          final progress = _progress.value;
          return CustomPaint(
            painter: _LiquidPainter(
              progress: progress,
              phase: _waves.value,
              waterColor: widget.waterColor,
            ),
            child: Center(
              child: Text(
                '${(progress * 100).round()}%',
                style: const TextStyle(
                  color: AppColors.background,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _LiquidPainter extends CustomPainter {
  const _LiquidPainter({
    required this.progress,
    required this.phase,
    required this.waterColor,
  });

  final double progress;
  final double phase;
  final Color waterColor;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final circle = Path()..addOval(rect);
    canvas.save();
    canvas.clipPath(circle);
    canvas.drawRect(rect, Paint()..color = AppColors.surfaceAlt);

    final baseline = size.height * (1 - progress);
    final amplitude = math.min(7.0, size.height * 0.045);
    for (var wave = 0; wave < 2; wave++) {
      final path = Path()..moveTo(0, baseline);
      for (var x = 0.0; x <= size.width; x += 2) {
        final angle =
            (x / size.width * 2 * math.pi) +
            (phase * 2 * math.pi) +
            (wave * math.pi);
        path.lineTo(x, baseline + math.sin(angle) * amplitude);
      }
      path
        ..lineTo(size.width, size.height)
        ..lineTo(0, size.height)
        ..close();
      canvas.drawPath(
        path,
        Paint()
          ..color = wave == 0 ? waterColor : waterColor.withValues(alpha: 0.65),
      );
    }

    canvas.restore();
    canvas.drawCircle(
      size.center(Offset.zero),
      size.width / 2 - 1,
      Paint()
        ..color = waterColor.withValues(alpha: 0.8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(covariant _LiquidPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.phase != phase ||
      oldDelegate.waterColor != waterColor;
}
