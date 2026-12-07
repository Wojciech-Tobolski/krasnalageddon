import 'package:material_ui/material_ui.dart';

/// The dwarf illustration of the mock-ups, drawn from their 64x64 SVG symbol.
class DwarfAvatar extends StatelessWidget {
  const DwarfAvatar({super.key, this.size = 48, this.faded = false});

  final double size;
  final bool faded;

  @override
  Widget build(BuildContext context) => Opacity(
    opacity: faded ? 0.55 : 1,
    child: CustomPaint(size: Size.square(size), painter: const _DwarfPainter()),
  );
}

class _DwarfPainter extends CustomPainter {
  const _DwarfPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 64);
    Paint fill(int argb) => Paint()..color = Color(argb);

    canvas.drawPath(
      Path()
        ..moveTo(32, 4)
        ..lineTo(49, 30)
        ..lineTo(15, 30)
        ..close(),
      fill(0xFFD7263D),
    );
    canvas.drawCircle(const Offset(32, 5), 3.5, fill(0xFFFFFFFF));
    canvas.drawRRect(RRect.fromLTRBR(13, 28, 51, 34, const Radius.circular(3)), fill(0xFFA81A2D));
    canvas.drawCircle(const Offset(32, 40), 11, fill(0xFFF5C9A6));
    canvas.drawCircle(const Offset(28, 38.5), 1.6, fill(0xFF1F2430));
    canvas.drawCircle(const Offset(36, 38.5), 1.6, fill(0xFF1F2430));
    canvas.drawCircle(const Offset(32, 42), 2.4, fill(0xFFE9A07E));
    final beard = Path()
      ..moveTo(21, 44)
      ..quadraticBezierTo(32, 66, 43, 44)
      ..quadraticBezierTo(38, 49, 32, 48)
      ..quadraticBezierTo(26, 49, 21, 44)
      ..close();
    canvas.drawPath(beard, fill(0xFFFFFFFF));
    canvas.drawPath(
      beard,
      Paint()
        ..color = const Color(0xFFE5E7EB)
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(_DwarfPainter oldDelegate) => false;
}
