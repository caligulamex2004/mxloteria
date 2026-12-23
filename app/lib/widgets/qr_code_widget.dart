import 'package:material_ui/material_ui.dart';
import 'package:qr/qr.dart';

import '../services/qr_svg_builder.dart';

/// Crisp offline vector QR code widget rendered with [CustomPainter] from
/// `package:qr` (zero platform channel dependencies).
class QrCodeWidget extends StatelessWidget {
  const QrCodeWidget({
    super.key,
    required this.data,
    this.size = 180,
    this.foregroundColor = const Color(0xFF181512),
    this.backgroundColor = const Color(0xFFFAF6F0),
    this.quietZoneModules = 3,
  });

  final String data;
  final double size;
  final Color foregroundColor;
  final Color backgroundColor;
  final int quietZoneModules;

  @override
  Widget build(BuildContext context) {
    final qrImage = QrSvgBuilder.encode(data);
    return Semantics(
      label: 'QR code for $data',
      image: true,
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _QrCodePainter(
            qrImage: qrImage,
            foregroundColor: foregroundColor,
            backgroundColor: backgroundColor,
            quietZoneModules: quietZoneModules,
          ),
        ),
      ),
    );
  }
}

class _QrCodePainter extends CustomPainter {
  const _QrCodePainter({
    required this.qrImage,
    required this.foregroundColor,
    required this.backgroundColor,
    required this.quietZoneModules,
  });

  final QrImage qrImage;
  final Color foregroundColor;
  final Color backgroundColor;
  final int quietZoneModules;

  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()..color = backgroundColor;
    canvas.drawRect(Offset.zero & size, bgPaint);

    final modules = qrImage.moduleCount;
    final totalModules = modules + quietZoneModules * 2;
    final side = size.shortestSide;
    final moduleSize = side / totalModules;
    final originX = (size.width - side) / 2;
    final originY = (size.height - side) / 2;

    final fgPaint = Paint()
      ..color = foregroundColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = false;

    for (var row = 0; row < modules; row++) {
      for (var col = 0; col < modules; col++) {
        if (qrImage.isDark(row, col)) {
          final left = originX + (col + quietZoneModules) * moduleSize;
          final top = originY + (row + quietZoneModules) * moduleSize;
          canvas.drawRect(
            Rect.fromLTWH(left, top, moduleSize + 0.15, moduleSize + 0.15),
            fgPaint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _QrCodePainter oldDelegate) {
    return oldDelegate.qrImage != qrImage ||
        oldDelegate.foregroundColor != foregroundColor ||
        oldDelegate.backgroundColor != backgroundColor ||
        oldDelegate.quietZoneModules != quietZoneModules;
  }
}
