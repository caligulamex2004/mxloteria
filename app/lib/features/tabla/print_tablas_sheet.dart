import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

import '../../core/game_controller.dart';
import '../../services/tabla_pdf_generator.dart';
import '../../theme/app_theme.dart';

/// Shows the **Print Tablas** modal bottom sheet for generating US Letter
/// (`8.5" × 11"`) printable PDF sheets of unique 4×4 Tablas for the active
/// deck.
Future<void> showPrintTablasSheet(
  BuildContext context, {
  required GameController controller,
  TablaPdfGenerator? generator,
}) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (BuildContext context) {
      return _PrintTablasSheetContent(
        controller: controller,
        generator: generator ?? TablaPdfGenerator(),
      );
    },
  );
}

class _PrintTablasSheetContent extends StatefulWidget {
  const _PrintTablasSheetContent({
    required this.controller,
    required this.generator,
  });

  final GameController controller;
  final TablaPdfGenerator generator;

  @override
  State<_PrintTablasSheetContent> createState() =>
      _PrintTablasSheetContentState();
}

class _PrintTablasSheetContentState extends State<_PrintTablasSheetContent> {
  static const List<int> _quickCounts = <int>[4, 6, 8, 12, 16];

  int _tablaCount = 6;
  TablaPrintLayout _layout = TablaPrintLayout.twoPerPage;
  bool _isGenerating = false;

  String _pdfFilename() {
    final deckId = widget.controller.deck.deckId;
    return 'loteria_${deckId}_${_tablaCount}_tablas.pdf';
  }

  Future<void> _runExport({required bool shareOnly}) async {
    if (_isGenerating) {
      return;
    }
    HapticFeedback.selectionClick();
    setState(() {
      _isGenerating = true;
    });

    try {
      final deck = widget.controller.deck;
      final style = widget.controller.deckStyle;
      final bytes = await widget.generator.generatePdf(
        deck: deck,
        themeStyle: style,
        count: _tablaCount,
        layout: _layout,
      );

      if (!mounted) {
        return;
      }

      if (shareOnly) {
        await Printing.sharePdf(
          bytes: bytes,
          filename: _pdfFilename(),
        );
      } else {
        final pageFormat = _layout == TablaPrintLayout.twoPerPage
            ? PdfPageFormat.letter.landscape
            : PdfPageFormat.letter;
        await Printing.layoutPdf(
          name: 'Lotería MX — ${deck.name} ($_tablaCount Tablas)',
          format: pageFormat,
          onLayout: (_) async => bytes,
        );
      }
    } catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not generate Tablas PDF: $error'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isGenerating = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final themeColors = LoteriaThemeColors.of(context);
    final deckName = widget.controller.activeDeckTheme.displayName;
    final pageCount = _layout.pageCountFor(_tablaCount);

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          key: const Key('print_tablas_sheet'),
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.print_outlined, color: colorScheme.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Print Tablas',
                    style: AppTheme.displaySerif(context, fontSize: 22),
                  ),
                ),
                Chip(
                  visualDensity: VisualDensity.compact,
                  label: Text(deckName),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Generate unique 4×4 Tablas on US Letter (8.5″ × 11″) paper with '
              'clean white outer margins for real-world frijolitos play.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 16),
            // Tabla Count Stepper + Presets
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: themeColors.mat.withValues(alpha: 0.65),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: themeColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'NUMBER OF UNIQUE TABLAS',
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                    letterSpacing: 0.8,
                                    fontWeight: FontWeight.w800,
                                  ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '$_tablaCount ${_tablaCount == 1 ? 'Tabla' : 'Tablas'} • '
                              '$pageCount ${pageCount == 1 ? 'page' : 'pages'}',
                              key: const Key('print_tablas_summary_text'),
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    fontFeatures: AppTheme.tabularFigures,
                                  ),
                            ),
                          ],
                        ),
                      ),
                      IconButton.filledTonal(
                        key: const Key('print_count_decrement'),
                        tooltip: 'Decrease count',
                        onPressed: _isGenerating ||
                                _tablaCount <= TablaPdfGenerator.minTablaCount
                            ? null
                            : () {
                                HapticFeedback.selectionClick();
                                setState(() => _tablaCount--);
                              },
                        icon: const Icon(Icons.remove),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filledTonal(
                        key: const Key('print_count_increment'),
                        tooltip: 'Increase count',
                        onPressed: _isGenerating ||
                                _tablaCount >= TablaPdfGenerator.maxTablaCount
                            ? null
                            : () {
                                HapticFeedback.selectionClick();
                                setState(() => _tablaCount++);
                              },
                        icon: const Icon(Icons.add),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      for (final preset in _quickCounts)
                        ChoiceChip(
                          key: Key('print_preset_$preset'),
                          visualDensity: VisualDensity.compact,
                          label: Text('$preset'),
                          selected: _tablaCount == preset,
                          onSelected: _isGenerating
                              ? null
                              : (_) {
                                  HapticFeedback.selectionClick();
                                  setState(() => _tablaCount = preset);
                                },
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            // Layout Selector: 2-up Landscape vs 1-up Portrait Large
            Text(
              'PAGE LAYOUT (US LETTER 8.5″ × 11″)',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    letterSpacing: 0.8,
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                for (final option in TablaPrintLayout.values) ...[
                  if (option != TablaPrintLayout.values.first)
                    const SizedBox(width: 10),
                  Expanded(
                    child: _LayoutOptionCard(
                      key: Key('print_layout_${option.name}'),
                      layout: option,
                      selected: _layout == option,
                      enabled: !_isGenerating,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _layout = option);
                      },
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 18),
            if (_isGenerating) ...[
              const LinearProgressIndicator(),
              const SizedBox(height: 8),
              Text(
                'Preparing $_tablaCount unique $deckName Tablas…',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
              ),
              const SizedBox(height: 12),
            ],
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    key: const Key('share_tablas_pdf_button'),
                    onPressed: _isGenerating
                        ? null
                        : () => _runExport(shareOnly: true),
                    icon: const Icon(Icons.share_outlined, size: 19),
                    label: const Text('Share PDF'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    key: const Key('print_tablas_confirm_button'),
                    onPressed: _isGenerating
                        ? null
                        : () => _runExport(shareOnly: false),
                    icon: const Icon(Icons.print, size: 19),
                    label: const Text('Print'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _LayoutOptionCard extends StatelessWidget {
  const _LayoutOptionCard({
    super.key,
    required this.layout,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final TablaPrintLayout layout;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final themeColors = LoteriaThemeColors.of(context);
    final borderColor =
        selected ? colorScheme.primary : themeColors.border;
    final bgColor = selected
        ? colorScheme.primary.withValues(alpha: themeColors.isDark ? 0.16 : 0.08)
        : themeColors.surface;

    return Material(
      color: bgColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: borderColor, width: selected ? 2 : 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: enabled ? onTap : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                layout == TablaPrintLayout.twoPerPage
                    ? Icons.view_column_outlined
                    : Icons.crop_portrait_outlined,
                color: selected
                    ? colorScheme.primary
                    : colorScheme.onSurfaceVariant,
                size: 22,
              ),
              const SizedBox(height: 6),
              Text(
                layout.title,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: selected
                          ? colorScheme.primary
                          : colorScheme.onSurface,
                    ),
              ),
              const SizedBox(height: 2),
              Text(
                layout.subtitle,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      fontSize: 11.5,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
