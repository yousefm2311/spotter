import 'package:flutter/material.dart';

enum OnboardingIllustrationKind { nearby, unified, mission }

final class OnboardingIllustration extends StatelessWidget {
  const OnboardingIllustration({required this.kind, super.key});

  final OnboardingIllustrationKind kind;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: AspectRatio(
        aspectRatio: 1.35,
        child: CustomPaint(
          painter: _OnboardingIllustrationPainter(kind, scheme),
        ),
      ),
    );
  }
}

final class _OnboardingIllustrationPainter extends CustomPainter {
  const _OnboardingIllustrationPainter(this.kind, this.scheme);

  final OnboardingIllustrationKind kind;
  final ColorScheme scheme;

  @override
  void paint(Canvas canvas, Size size) {
    final bg = Paint()..color = scheme.surfaceContainerHighest;
    final primary = Paint()..color = scheme.primary;
    final secondary = Paint()..color = scheme.secondary;
    final tertiary = Paint()..color = scheme.tertiary;
    final outline = Paint()
      ..color = scheme.outlineVariant
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(28),
    );
    canvas.drawRRect(rrect, bg);

    switch (kind) {
      case OnboardingIllustrationKind.nearby:
        _nearby(canvas, size, primary, secondary, tertiary, outline);
      case OnboardingIllustrationKind.unified:
        _unified(canvas, size, primary, secondary, tertiary, outline);
      case OnboardingIllustrationKind.mission:
        _mission(canvas, size, primary, secondary, tertiary, outline);
    }
  }

  void _nearby(
    Canvas canvas,
    Size size,
    Paint primary,
    Paint secondary,
    Paint tertiary,
    Paint outline,
  ) {
    final a = Offset(size.width * 0.24, size.height * 0.62);
    final b = Offset(size.width * 0.72, size.height * 0.36);
    canvas.drawLine(a, b, outline);
    canvas.drawCircle(a, size.width * 0.08, primary);
    canvas.drawCircle(b, size.width * 0.08, secondary);
    canvas.drawCircle(Offset(size.width * 0.5, size.height * 0.5), 5, tertiary);
    _pin(canvas, Offset(size.width * 0.72, size.height * 0.36), tertiary);
  }

  void _unified(
    Canvas canvas,
    Size size,
    Paint primary,
    Paint secondary,
    Paint tertiary,
    Paint outline,
  ) {
    final center = Offset(size.width * 0.5, size.height * 0.48);
    canvas.drawCircle(center, size.width * 0.15, primary);
    canvas.drawCircle(
      Offset(size.width * 0.27, size.height * 0.5),
      26,
      secondary,
    );
    canvas.drawCircle(
      Offset(size.width * 0.73, size.height * 0.5),
      26,
      tertiary,
    );
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: size.width * 0.28),
      0.2,
      2.7,
      false,
      outline,
    );
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: size.width * 0.28),
      3.35,
      2.7,
      false,
      outline,
    );
  }

  void _mission(
    Canvas canvas,
    Size size,
    Paint primary,
    Paint secondary,
    Paint tertiary,
    Paint outline,
  ) {
    final path = Path()
      ..moveTo(size.width * 0.18, size.height * 0.65)
      ..cubicTo(
        size.width * 0.38,
        size.height * 0.2,
        size.width * 0.58,
        size.height * 0.82,
        size.width * 0.82,
        size.height * 0.34,
      );
    canvas.drawPath(path, outline);
    _pin(canvas, Offset(size.width * 0.18, size.height * 0.65), primary);
    _pin(canvas, Offset(size.width * 0.82, size.height * 0.34), secondary);
    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        size.width * 0.38,
        size.height * 0.43,
        size.width * 0.23,
        size.height * 0.19,
      ),
      const Radius.circular(12),
    );
    canvas.drawRRect(rect, tertiary);
  }

  void _pin(Canvas canvas, Offset center, Paint paint) {
    canvas.drawCircle(center, 15, paint);
    canvas.drawCircle(
      center,
      6,
      Paint()..color = scheme.onPrimary.withValues(alpha: 0.78),
    );
  }

  @override
  bool shouldRepaint(covariant _OnboardingIllustrationPainter oldDelegate) {
    return oldDelegate.kind != kind || oldDelegate.scheme != scheme;
  }
}
