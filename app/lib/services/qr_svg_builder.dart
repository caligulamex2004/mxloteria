import 'package:qr/qr.dart';

/// Builds a crisp, self-contained SVG QR code string with zero external
/// dependencies so both the TV receiver (`GET /qr.svg`) and tests work
/// 100% offline on local Wi-Fi.
class QrSvgBuilder {
  const QrSvgBuilder._();

  static QrImage encode(
    String data, {
    QrErrorCorrectLevel errorCorrectLevel = QrErrorCorrectLevel.medium,
  }) {
    final code = QrCode(
      payload: QrPayload.fromString(data),
      errorCorrectLevel: errorCorrectLevel,
    );
    return QrImage(code);
  }

  static String buildSvg(
    String data, {
    int quietZone = 3,
    String darkColor = '#181512',
    String lightColor = '#FAF6F0',
  }) {
    final image = encode(data);
    final modules = image.moduleCount;
    final size = modules + quietZone * 2;
    final path = StringBuffer();

    for (var row = 0; row < modules; row++) {
      for (var col = 0; col < modules; col++) {
        if (image.isDark(row, col)) {
          final x = col + quietZone;
          final y = row + quietZone;
          path.write('M$x ${y}h1v1h-1z');
        }
      }
    }

    return '<svg xmlns="http://www.w3.org/2000/svg" '
        'viewBox="0 0 $size $size" shape-rendering="crispEdges" '
        'role="img" aria-label="QR code to join Lotería Party Play">'
        '<rect width="$size" height="$size" fill="$lightColor"/>'
        '<path d="$path" fill="$darkColor"/>'
        '</svg>';
  }
}
