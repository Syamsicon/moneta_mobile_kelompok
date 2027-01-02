import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class MonetaLogo extends StatelessWidget {
  final double size;
  final Color backgroundColor;
  final Color markColor;

  const MonetaLogo({
    super.key,
    this.size = 48,
    this.backgroundColor = AppColors.brandPrimary,
    this.markColor = AppColors.brandOnPrimary,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(size * 14 / 48),
      ),
      child: CustomPaint(
        painter: _MonetaMarkPainter(color: markColor),
      ),
    );
  }
}

class _MonetaMarkPainter extends CustomPainter {
  final Color color;

  const _MonetaMarkPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final scaleX = size.width / 48.0;
    final scaleY = size.height / 48.0;

    Offset p(double x, double y) => Offset((x + 13.0) * scaleX, (y + 13.0) * scaleY);

    final path = Path()
      ..moveTo(p(0.0, 22.0).dx, p(0.0, 22.0).dy)
      ..lineTo(p(0.0, 0.0).dx, p(0.0, 0.0).dy)
      ..lineTo(p(5.5, 0.0).dx, p(5.5, 0.0).dy)
      ..lineTo(p(11.0, 9.9).dx, p(11.0, 9.9).dy)
      ..lineTo(p(16.5, 0.0).dx, p(16.5, 0.0).dy)
      ..lineTo(p(22.0, 0.0).dx, p(22.0, 0.0).dy)
      ..lineTo(p(22.0, 22.0).dx, p(22.0, 22.0).dy)
      ..lineTo(p(17.05, 22.0).dx, p(17.05, 22.0).dy)
      ..lineTo(p(17.05, 8.25).dx, p(17.05, 8.25).dy)
      ..lineTo(p(11.0, 18.7).dx, p(11.0, 18.7).dy)
      ..lineTo(p(4.95, 8.25).dx, p(4.95, 8.25).dy)
      ..lineTo(p(4.95, 22.0).dx, p(4.95, 22.0).dy)
      ..close();

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _MonetaMarkPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}
