import 'package:flutter/material.dart';
import 'package:get/get.dart';

final class SpotterMark extends StatelessWidget {
  const SpotterMark({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final size = compact ? 40.0 : 56.0;
    return Semantics(
      label: 'launch.logoLabel'.tr,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: scheme.primary,
              borderRadius: BorderRadius.circular(14),
            ),
            child: CustomPaint(painter: _SpotterGlyphPainter(scheme.onPrimary)),
          ),
          if (compact) const SizedBox.shrink() else const SizedBox(width: 12),
          if (compact)
            const SizedBox.shrink()
          else
            Text(
              'app.name'.tr,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: scheme.onSurface,
              ),
            ),
        ],
      ),
    );
  }
}

final class _SpotterGlyphPainter extends CustomPainter {
  const _SpotterGlyphPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.08
      ..strokeCap = StrokeCap.round;
    final center = Offset(size.width / 2, size.height / 2);
    canvas.drawCircle(center, size.width * 0.23, paint);
    canvas.drawLine(
      Offset(size.width * 0.68, size.height * 0.68),
      Offset(size.width * 0.82, size.height * 0.82),
      paint,
    );
    canvas.drawCircle(center, size.width * 0.07, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _SpotterGlyphPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}
