import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../core/tabla_generator.dart';
import '../models/models.dart';

/// Page layout options for US Letter (`8.5" × 11"`) printable Tablas PDFs.
enum TablaPrintLayout {
  /// Two traditional-sized Tablas side-by-side on Landscape US Letter
  /// (`11" × 8.5"`) separated by a subtle dashed cut line.
  twoPerPage,

  /// One large, easy-to-read Tabla centered on Portrait US Letter
  /// (`8.5" × 11"`).
  onePerPage,
}

extension TablaPrintLayoutX on TablaPrintLayout {
  String get title => switch (this) {
        TablaPrintLayout.twoPerPage => '2 per Page',
        TablaPrintLayout.onePerPage => '1 per Page (Large)',
      };

  String get subtitle => switch (this) {
        TablaPrintLayout.twoPerPage => 'Landscape • Cut line',
        TablaPrintLayout.onePerPage => 'Portrait • Extra big',
      };

  int pageCountFor(int tablaCount) => switch (this) {
        TablaPrintLayout.twoPerPage => (tablaCount + 1) ~/ 2,
        TablaPrintLayout.onePerPage => tablaCount,
      };
}

/// Decodes a bundled card asset (`.webp` / `.png` / `.jpg`) into PNG bytes
/// suitable for embedding in a PDF document.
typedef CardImageDecoder = Future<Uint8List?> Function(
  String assetPath, {
  int targetWidth,
});

/// Generates print-ready US Letter (`8.5" × 11"`) multi-page PDF documents
/// containing unique 4×4 Lotería Tablas for any unlocked [ThemeDeck] (Classic,
/// Día de Muertos, or future premium decks).
class TablaPdfGenerator {
  TablaPdfGenerator({
    AssetBundle? bundle,
    this.imageDecoder,
    this.random,
  }) : _bundle = bundle ?? rootBundle;

  static const int minTablaCount = 1;
  static const int maxTablaCount = 24;
  static const double _cardAspectRatio = 2 / 3;

  final AssetBundle _bundle;
  final CardImageDecoder? imageDecoder;
  final Random? random;

  /// Generates [count] unique 4×4 Tablas from [deck] formatted with [layout]
  /// and returns the complete PDF file bytes.
  Future<Uint8List> generatePdf({
    required ThemeDeck deck,
    required DeckThemeStyle themeStyle,
    required int count,
    required TablaPrintLayout layout,
    int decodeTargetWidth = 320,
  }) async {
    final clampedCount = count.clamp(minTablaCount, maxTablaCount);
    final generator = TablaGenerator(random: random);
    final tablas = generator.generateMultiple(
      deck,
      clampedCount,
      uniqueCardSets: true,
    );

    return buildPdfFromTablas(
      deck: deck,
      themeStyle: themeStyle,
      tablas: tablas,
      layout: layout,
      decodeTargetWidth: decodeTargetWidth,
    );
  }

  /// Renders a pre-generated list of [tablas] into US Letter PDF bytes.
  Future<Uint8List> buildPdfFromTablas({
    required ThemeDeck deck,
    required DeckThemeStyle themeStyle,
    required List<Tabla> tablas,
    required TablaPrintLayout layout,
    int decodeTargetWidth = 320,
  }) async {
    if (tablas.isEmpty) {
      throw ArgumentError.value(tablas, 'tablas', 'Must not be empty.');
    }

    // Pre-decode each distinct card artwork once so 24 Tablas stay fast.
    final imageCache = <int, pw.MemoryImage?>{};
    final uniqueCards = <int, LoteriaCard>{};
    for (final tabla in tablas) {
      for (final card in tabla.cells) {
        uniqueCards.putIfAbsent(card.id, () => card);
      }
    }
    for (final card in uniqueCards.values) {
      final pngBytes = await _decodeCardAsset(
        card.imagePath,
        targetWidth: decodeTargetWidth,
      );
      imageCache[card.id] = pngBytes != null ? pw.MemoryImage(pngBytes) : null;
    }

    final doc = pw.Document(
      title: 'Lotería MX — ${deck.name} Tablas',
      author: 'Lotería MX',
    );

    final palette = _PdfPalette.fromDeckStyle(themeStyle);
    final serifBold = pw.Font.timesBold();
    final sansBold = pw.Font.helveticaBold();
    final sansRegular = pw.Font.helvetica();

    if (layout == TablaPrintLayout.onePerPage) {
      for (var i = 0; i < tablas.length; i++) {
        doc.addPage(
          pw.Page(
            pageFormat: PdfPageFormat.letter,
            margin: const pw.EdgeInsets.all(28),
            build: (pw.Context context) {
              return pw.Center(
                child: _buildTablaSheet(
                  tabla: tablas[i],
                  tablaNumber: i + 1,
                  deckName: deck.name,
                  palette: palette,
                  imageCache: imageCache,
                  maxWidth: 510,
                  maxHeight: 736,
                  serifBold: serifBold,
                  sansBold: sansBold,
                  sansRegular: sansRegular,
                ),
              );
            },
          ),
        );
      }
    } else {
      // 2-up Landscape US Letter (792pt × 612pt) with subtle dashed cut line.
      for (var i = 0; i < tablas.length; i += 2) {
        final leftTabla = tablas[i];
        final rightTabla = (i + 1 < tablas.length) ? tablas[i + 1] : null;
        doc.addPage(
          pw.Page(
            pageFormat: PdfPageFormat.letter.landscape,
            margin: const pw.EdgeInsets.symmetric(horizontal: 22, vertical: 20),
            build: (pw.Context context) {
              return pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                children: [
                  pw.Expanded(
                    child: pw.Center(
                      child: _buildTablaSheet(
                        tabla: leftTabla,
                        tablaNumber: i + 1,
                        deckName: deck.name,
                        palette: palette,
                        imageCache: imageCache,
                        maxWidth: 360,
                        maxHeight: 572,
                        serifBold: serifBold,
                        sansBold: sansBold,
                        sansRegular: sansRegular,
                      ),
                    ),
                  ),
                  pw.SizedBox(
                    width: 24,
                    child: _buildDashedCutLine(),
                  ),
                  pw.Expanded(
                    child: rightTabla == null
                        ? pw.SizedBox()
                        : pw.Center(
                            child: _buildTablaSheet(
                              tabla: rightTabla,
                              tablaNumber: i + 2,
                              deckName: deck.name,
                              palette: palette,
                              imageCache: imageCache,
                              maxWidth: 360,
                              maxHeight: 572,
                              serifBold: serifBold,
                              sansBold: sansBold,
                              sansRegular: sansRegular,
                            ),
                          ),
                  ),
                ],
              );
            },
          ),
        );
      }
    }

    return doc.save();
  }

  Future<Uint8List?> _decodeCardAsset(
    String assetPath, {
    required int targetWidth,
  }) async {
    final customDecoder = imageDecoder;
    if (customDecoder != null) {
      return customDecoder(assetPath, targetWidth: targetWidth);
    }
    try {
      final rawData = await _bundle.load(assetPath);
      final bytes = rawData.buffer.asUint8List(
        rawData.offsetInBytes,
        rawData.lengthInBytes,
      );
      final codec = await ui.instantiateImageCodec(
        bytes,
        targetWidth: targetWidth,
      );
      final frame = await codec.getNextFrame();
      final pngData = await frame.image.toByteData(
        format: ui.ImageByteFormat.png,
      );
      frame.image.dispose();
      codec.dispose();
      return pngData?.buffer.asUint8List();
    } catch (_) {
      return null;
    }
  }

  pw.Widget _buildDashedCutLine() {
    return pw.Center(
      child: pw.Column(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: List<pw.Widget>.generate(
          36,
          (_) => pw.Container(
            width: 0.75,
            height: 8,
            color: PdfColors.grey400,
          ),
        ),
      ),
    );
  }

  pw.Widget _buildTablaSheet({
    required Tabla tabla,
    required int tablaNumber,
    required String deckName,
    required _PdfPalette palette,
    required Map<int, pw.MemoryImage?> imageCache,
    required double maxWidth,
    required double maxHeight,
    required pw.Font serifBold,
    required pw.Font sansBold,
    required pw.Font sansRegular,
  }) {
    const double headerHeight = 24;
    const double footerHeight = 16;
    const double outerPad = 8;
    const double cellGap = 4;
    const double chromeVertical = headerHeight + footerHeight + outerPad * 2 + 12;

    final availW = maxWidth - outerPad * 2 - cellGap * 3;
    final availH = maxHeight - chromeVertical - cellGap * 3;
    final cellWFromW = availW / Tabla.gridSize;
    final cellWFromH = (availH / Tabla.gridSize) * _cardAspectRatio;
    final cellW = min(cellWFromW, cellWFromH);
    final cellH = cellW / _cardAspectRatio;
    final boardW = cellW * Tabla.gridSize + cellGap * 3;
    final totalW = boardW + outerPad * 2;

    return pw.Container(
      width: totalW,
      padding: const pw.EdgeInsets.all(outerPad),
      decoration: pw.BoxDecoration(
        color: PdfColors.white,
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
        border: pw.Border.all(color: palette.outerBorder, width: 2),
      ),
      child: pw.Column(
        mainAxisSize: pw.MainAxisSize.min,
        children: [
          // Header: Lotería Mexicana + Deck Name + Tabla #
          pw.SizedBox(
            height: headerHeight,
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                pw.Text(
                  'LOTERÍA MEXICANA',
                  style: pw.TextStyle(
                    font: serifBold,
                    fontSize: cellW * 0.145,
                    color: palette.outerBorder,
                    letterSpacing: 1.1,
                  ),
                ),
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2.5,
                  ),
                  decoration: pw.BoxDecoration(
                    color: palette.outerBorder,
                    borderRadius: const pw.BorderRadius.all(
                      pw.Radius.circular(4),
                    ),
                  ),
                  child: pw.Text(
                    'TABLA #$tablaNumber',
                    style: pw.TextStyle(
                      font: sansBold,
                      fontSize: cellW * 0.11,
                      color: PdfColors.white,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 5),
          // 4×4 Grid of Cards
          for (var row = 0; row < Tabla.gridSize; row++) ...[
            if (row > 0) pw.SizedBox(height: cellGap),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.center,
              children: [
                for (var col = 0; col < Tabla.gridSize; col++) ...[
                  if (col > 0) pw.SizedBox(width: cellGap),
                  _buildCardCell(
                    card: tabla.cells[row * Tabla.gridSize + col],
                    image: imageCache[tabla.cells[row * Tabla.gridSize + col].id],
                    width: cellW,
                    height: cellH,
                    palette: palette,
                    serifBold: serifBold,
                    sansBold: sansBold,
                  ),
                ],
              ],
            ),
          ],
          pw.SizedBox(height: 5),
          // Clean footer
          pw.SizedBox(
            height: footerHeight,
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                pw.Text(
                  deckName,
                  style: pw.TextStyle(
                    font: sansBold,
                    fontSize: 8.5,
                    color: PdfColors.grey700,
                  ),
                ),
                pw.Text(
                  'Lotería MX | Tabla #$tablaNumber',
                  style: pw.TextStyle(
                    font: sansRegular,
                    fontSize: 8,
                    color: PdfColors.grey600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildCardCell({
    required LoteriaCard card,
    required pw.MemoryImage? image,
    required double width,
    required double height,
    required _PdfPalette palette,
    required pw.Font serifBold,
    required pw.Font sansBold,
  }) {
    final inset = width * 0.04;

    return pw.Container(
      width: width,
      height: height,
      decoration: pw.BoxDecoration(
        color: palette.background,
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(3)),
        border: pw.Border.all(color: palette.outerBorder, width: 1.1),
      ),
      child: pw.ClipRRect(
        horizontalRadius: 2.5,
        verticalRadius: 2.5,
        child: pw.Stack(
          fit: pw.StackFit.expand,
          children: [
            if (image != null)
              pw.Image(image, fit: pw.BoxFit.cover)
            else
              pw.Center(
                child: pw.Text(
                  '#${card.id}',
                  style: pw.TextStyle(
                    font: serifBold,
                    fontSize: width * 0.24,
                    color: palette.outerBorder,
                  ),
                ),
              ),
            // Inner frame line (or Lucha Libre triple green/white/red ring ropes + circular posts)
            if (palette.isLuchaRing) ...[
              pw.Positioned.fill(
                child: pw.Padding(
                  padding: pw.EdgeInsets.all(inset * 0.7),
                  child: pw.Container(
                    decoration: pw.BoxDecoration(
                      border: pw.Border.all(
                        color: const PdfColor.fromInt(0xFF009B4D),
                        width: 0.9,
                      ),
                    ),
                    padding: const pw.EdgeInsets.all(1.1),
                    child: pw.Container(
                      decoration: pw.BoxDecoration(
                        border: pw.Border.all(
                          color: PdfColors.white,
                          width: 0.9,
                        ),
                      ),
                      padding: const pw.EdgeInsets.all(1.1),
                      child: pw.Container(
                        decoration: pw.BoxDecoration(
                          border: pw.Border.all(
                            color: const PdfColor.fromInt(0xFFE63946),
                            width: 0.9,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              for (final (top, bottom, left, right) in <(double?, double?, double?, double?)>[
                (inset * 0.45, null, inset * 0.45, null),
                (inset * 0.45, null, null, inset * 0.45),
                (null, inset * 0.45, inset * 0.45, null),
                (null, inset * 0.45, null, inset * 0.45),
              ])
                pw.Positioned(
                  top: top,
                  bottom: bottom,
                  left: left,
                  right: right,
                  child: pw.Container(
                    width: width * 0.085,
                    height: width * 0.085,
                    decoration: pw.BoxDecoration(
                      shape: pw.BoxShape.circle,
                      color: const PdfColor.fromInt(0xFFFFD166),
                      border: pw.Border.all(
                        color: const PdfColor.fromInt(0xFF0D1B4C),
                        width: 0.7,
                      ),
                    ),
                  ),
                ),
            ] else if (palette.isVintagePostcard) ...[
              pw.Positioned.fill(
                child: pw.Padding(
                  padding: pw.EdgeInsets.all(inset * 0.8),
                  child: pw.Container(
                    decoration: pw.BoxDecoration(
                      border: pw.Border.all(
                        color: palette.outerBorder,
                        width: 1.05,
                      ),
                    ),
                    padding: const pw.EdgeInsets.all(1.4),
                    child: pw.Container(
                      decoration: pw.BoxDecoration(
                        border: pw.Border.all(
                          color: palette.innerBorder,
                          width: 0.75,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              for (final (top, bottom, left, right) in <(double?, double?, double?, double?)>[
                (inset * 0.45, null, inset * 0.45, null),
                (inset * 0.45, null, null, inset * 0.45),
                (null, inset * 0.45, inset * 0.45, null),
                (null, inset * 0.45, null, inset * 0.45),
              ])
                pw.Positioned(
                  top: top,
                  bottom: bottom,
                  left: left,
                  right: right,
                  child: pw.Container(
                    width: width * 0.068,
                    height: width * 0.068,
                    decoration: pw.BoxDecoration(
                      color: const PdfColor.fromInt(0xFFD99A2B),
                      border: pw.Border.all(
                        color: palette.innerBorder,
                        width: 0.65,
                      ),
                    ),
                  ),
                ),
            ] else if (palette.isMesoamericanGreca) ...[
              pw.Positioned.fill(
                child: pw.Padding(
                  padding: pw.EdgeInsets.all(inset * 0.8),
                  child: pw.Container(
                    decoration: pw.BoxDecoration(
                      border: pw.Border.all(
                        color: palette.outerBorder,
                        width: 1.1,
                      ),
                    ),
                    padding: const pw.EdgeInsets.all(1.3),
                    child: pw.Container(
                      decoration: pw.BoxDecoration(
                        border: pw.Border.all(
                          color: palette.innerBorder,
                          width: 0.75,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              for (final (top, bottom, left, right) in <(double?, double?, double?, double?)>[
                (inset * 0.5, null, inset * 0.5, null),
                (inset * 0.5, null, null, inset * 0.5),
                (null, inset * 0.5, inset * 0.5, null),
                (null, inset * 0.5, null, inset * 0.5),
              ])
                pw.Positioned(
                  top: top,
                  bottom: bottom,
                  left: left,
                  right: right,
                  child: pw.Container(
                    width: width * 0.088,
                    height: width * 0.088,
                    decoration: pw.BoxDecoration(
                      color: palette.outerBorder,
                      border: pw.Border.all(
                        color: palette.innerBorder,
                        width: 0.75,
                      ),
                    ),
                    padding: const pw.EdgeInsets.all(1.2),
                    child: pw.Container(
                      decoration: pw.BoxDecoration(
                        color: palette.innerBorder,
                      ),
                    ),
                  ),
                ),
            ] else if (palette.isVintagePostcard) ...[
              pw.Positioned.fill(
                child: pw.Padding(
                  padding: pw.EdgeInsets.all(inset * 0.8),
                  child: pw.Container(
                    decoration: pw.BoxDecoration(
                      border: pw.Border.all(
                        color: palette.outerBorder,
                        width: 1.05,
                      ),
                    ),
                    padding: const pw.EdgeInsets.all(1.4),
                    child: pw.Container(
                      decoration: pw.BoxDecoration(
                        border: pw.Border.all(
                          color: palette.innerBorder,
                          width: 0.75,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              for (final (top, bottom, left, right) in <(double?, double?, double?, double?)>[
                (inset * 0.45, null, inset * 0.45, null),
                (inset * 0.45, null, null, inset * 0.45),
                (null, inset * 0.45, inset * 0.45, null),
                (null, inset * 0.45, null, inset * 0.45),
              ])
                pw.Positioned(
                  top: top,
                  bottom: bottom,
                  left: left,
                  right: right,
                  child: pw.Container(
                    width: width * 0.068,
                    height: width * 0.068,
                    decoration: pw.BoxDecoration(
                      color: const PdfColor.fromInt(0xFFD99A2B),
                      border: pw.Border.all(
                        color: palette.innerBorder,
                        width: 0.65,
                      ),
                    ),
                  ),
                ),
            ] else if (palette.isTalaveraKitchen) ...[
              pw.Positioned.fill(
                child: pw.Padding(
                  padding: pw.EdgeInsets.all(inset * 0.8),
                  child: pw.Container(
                    decoration: pw.BoxDecoration(
                      border: pw.Border.all(
                        color: palette.outerBorder,
                        width: 1.05,
                      ),
                    ),
                    padding: const pw.EdgeInsets.all(1.4),
                    child: pw.Container(
                      decoration: pw.BoxDecoration(
                        border: pw.Border.all(
                          color: palette.innerBorder,
                          width: 0.75,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              for (final (top, bottom, left, right) in <(double?, double?, double?, double?)>[
                (inset * 0.45, null, inset * 0.45, null),
                (inset * 0.45, null, null, inset * 0.45),
                (null, inset * 0.45, inset * 0.45, null),
                (null, inset * 0.45, null, inset * 0.45),
              ])
                pw.Positioned(
                  top: top,
                  bottom: bottom,
                  left: left,
                  right: right,
                  child: pw.Container(
                    width: width * 0.082,
                    height: width * 0.082,
                    decoration: pw.BoxDecoration(
                      color: const PdfColor.fromInt(0xFFFDF3E1),
                      border: pw.Border.all(
                        color: palette.innerBorder,
                        width: 0.65,
                      ),
                    ),
                    padding: const pw.EdgeInsets.all(1.2),
                    child: pw.Container(
                      decoration: pw.BoxDecoration(
                        color: palette.outerBorder,
                      ),
                    ),
                  ),
                ),
            ] else
              pw.Positioned.fill(
                child: pw.Padding(
                  padding: pw.EdgeInsets.all(inset),
                  child: pw.Container(
                    decoration: pw.BoxDecoration(
                      border: pw.Border.all(
                        color: palette.outerBorder,
                        width: 0.7,
                      ),
                    ),
                  ),
                ),
              ),
            // Top-left card number badge
            pw.Positioned(
              top: inset * 1.45,
              left: inset * 1.45,
              child: pw.Container(
                padding: pw.EdgeInsets.symmetric(
                  horizontal: width * 0.04,
                  vertical: width * 0.015,
                ),
                decoration: pw.BoxDecoration(
                  color: palette.badgeBackground,
                  borderRadius: const pw.BorderRadius.all(
                    pw.Radius.circular(2),
                  ),
                  border: pw.Border.all(
                    color: palette.outerBorder,
                    width: 0.65,
                  ),
                ),
                child: pw.Text(
                  '${card.id}',
                  style: pw.TextStyle(
                    font: sansBold,
                    fontSize: width * 0.085,
                    color: palette.badgeText,
                  ),
                ),
              ),
            ),
            // Bottom title banner
            pw.Positioned(
              left: inset * 1.3,
              right: inset * 1.3,
              bottom: inset * 1.3,
              child: pw.Container(
                padding: pw.EdgeInsets.symmetric(
                  horizontal: width * 0.03,
                  vertical: width * 0.022,
                ),
                decoration: pw.BoxDecoration(
                  color: palette.bannerBackground,
                  borderRadius: const pw.BorderRadius.all(
                    pw.Radius.circular(2),
                  ),
                  border: pw.Border.all(
                    color: palette.outerBorder,
                    width: 0.7,
                  ),
                ),
                child: pw.FittedBox(
                  fit: pw.BoxFit.scaleDown,
                  child: pw.Text(
                    card.name.toUpperCase(),
                    maxLines: 1,
                    softWrap: false,
                    style: pw.TextStyle(
                      font: serifBold,
                      fontSize: width * 0.09,
                      color: palette.bannerText,
                      letterSpacing: 0.35,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PdfPalette {
  const _PdfPalette({
    required this.background,
    required this.outerBorder,
    required this.innerBorder,
    required this.badgeBackground,
    required this.badgeText,
    required this.bannerBackground,
    required this.bannerText,
    this.isLuchaRing = false,
    this.isMesoamericanGreca = false,
    this.isVintagePostcard = false,
    this.isTalaveraKitchen = false,
  });

  factory _PdfPalette.fromDeckStyle(DeckThemeStyle style) {
    return _PdfPalette(
      background: _toPdfColor(style.backgroundColor),
      outerBorder: _toPdfColor(style.outerBorderColor),
      innerBorder: _toPdfColor(style.innerBorderColor),
      badgeBackground: _toPdfColor(style.badgeBackgroundColor),
      badgeText: _toPdfColor(style.badgeTextColor),
      bannerBackground: _toPdfColor(style.bannerBackgroundColor),
      bannerText: _toPdfColor(style.bannerTextColor),
      isLuchaRing: style.frameStyle == CardFrameStyle.luchaRing,
      isMesoamericanGreca: style.frameStyle == CardFrameStyle.mesoamericanGreca,
      isVintagePostcard: style.frameStyle == CardFrameStyle.vintagePostcard,
      isTalaveraKitchen: style.frameStyle == CardFrameStyle.talaveraKitchen,
    );
  }

  final PdfColor background;
  final PdfColor outerBorder;
  final PdfColor innerBorder;
  final PdfColor badgeBackground;
  final PdfColor badgeText;
  final PdfColor bannerBackground;
  final PdfColor bannerText;
  final bool isLuchaRing;
  final bool isMesoamericanGreca;
  final bool isVintagePostcard;
  final bool isTalaveraKitchen;

  static PdfColor _toPdfColor(ui.Color color) {
    return PdfColor.fromInt(color.toARGB32());
  }
}
