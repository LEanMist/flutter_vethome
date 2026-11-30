import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_inset_shadow/flutter_inset_shadow.dart' as inset_shadow;

class CirculoEstilizado extends StatelessWidget {
  const CirculoEstilizado({
    super.key, 
    required this.tamanho, 
    this.child
  });

  final double tamanho;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: tamanho,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ClipOval(
            child:
                child ??
                Image.asset(
                  'assets/imagens/VetHome_logo_1.jpg',
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) =>
                      const ColoredBox(color: Color(0xFFFAD3D5)),
                ),
          ),
          const DecoratedBox(
            decoration: inset_shadow.BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                inset_shadow.BoxShadow(
                  color: Color.fromARGB(184, 142, 135, 135),
                  blurRadius: 1,
                  offset: Offset(2, 2),
                  inset: true,
                ),
              ],
            ),
          ),
          CustomPaint(painter: ContornoLogoPainter()),
        ],
      ),
    );
  }
}

class ContornoLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(1.5, 1.5, size.width - 2, size.height - 2);
    const startAngle = math.pi / -13;
    const sweepAngle = math.pi / 1.6;

    final brilho = Paint()
      ..color = Colors.white.withValues(alpha: 0.2)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
    canvas.drawArc(rect, startAngle, sweepAngle, false, brilho);

    final contorno = Paint()
      ..color = Colors.white.withValues(alpha: 0.9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, startAngle, sweepAngle, false, contorno);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
