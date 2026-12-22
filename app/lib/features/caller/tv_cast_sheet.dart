import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../core/game_controller.dart';
import '../../services/tv_cast_server.dart';
import '../../theme/app_theme.dart';

/// Shows the **Cast to TV** modal bottom sheet for broadcasting the live Gritón
/// card display over local Wi-Fi to any Smart TV, laptop, or tablet browser.
Future<void> showTvCastSheet(
  BuildContext context, {
  required GameController controller,
}) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (BuildContext context) {
      return _TvCastSheetContent(controller: controller);
    },
  );
}

class _TvCastSheetContent extends StatelessWidget {
  const _TvCastSheetContent({required this.controller});

  final GameController controller;

  Future<void> _copyUrl(BuildContext context, String url) async {
    await Clipboard.setData(ClipboardData(text: url));
    if (!context.mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Copied $url'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return ListenableBuilder(
      listenable: controller,
      builder: (BuildContext context, _) {
        final status = controller.tvCastStatus.value;
        final primaryUrl = status.primaryUrl;
        final localhostUrl = status.localhostUrl;
        final showSecondaryLocalhost =
            localhostUrl != null && localhostUrl != primaryUrl;

        return SafeArea(
          child: Padding(
            key: const Key('tv_cast_sheet'),
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      status.isRunning ? Icons.cast_connected : Icons.cast,
                      color: status.isRunning
                          ? AppTheme.vermilion
                          : colorScheme.primary,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Cast to TV Screen',
                        style: AppTheme.displaySerif(context, fontSize: 22),
                      ),
                    ),
                    _StatusBadge(status: status),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Share the live Gritón spotlight on any Smart TV, laptop, or '
                  'tablet browser connected to the same Wi-Fi network.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                ),
                const SizedBox(height: 16),
                if (status.errorMessage != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.vermilion.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppTheme.vermilion.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Text(
                      status.errorMessage!,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppTheme.vermilion,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
                if (status.isRunning && primaryUrl != null) ...[
                  Container(
                    padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
                    decoration: BoxDecoration(
                      color: AppTheme.linenMat.withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppTheme.hairlineBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'OPEN ON YOUR TV OR LAPTOP BROWSER',
                          style:
                              Theme.of(context).textTheme.labelSmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                    letterSpacing: 0.8,
                                    fontWeight: FontWeight.w800,
                                  ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Expanded(
                              child: SelectableText(
                                primaryUrl,
                                key: const Key('tv_cast_url_text'),
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(
                                      fontFamily: 'monospace',
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.deepInk,
                                    ),
                              ),
                            ),
                            IconButton(
                              key: const Key('tv_cast_copy_button'),
                              tooltip: 'Copy URL',
                              onPressed: () => _copyUrl(context, primaryUrl),
                              icon: const Icon(Icons.copy_rounded, size: 20),
                            ),
                          ],
                        ),
                        if (showSecondaryLocalhost) ...[
                          const SizedBox(height: 4),
                          Text(
                            'Same-device simulator / Mac preview: $localhostUrl',
                            style:
                                Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: colorScheme.onSurfaceVariant,
                                      fontFamily: 'monospace',
                                      fontSize: 11.5,
                                    ),
                          ),
                        ] else if (status.isLoopbackOnly) ...[
                          const SizedBox(height: 4),
                          Text(
                            'Local preview mode (open in your Mac browser). On a physical phone over Wi-Fi, this automatically serves your LAN IP to TVs.',
                            style:
                                Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: colorScheme.onSurfaceVariant,
                                      fontSize: 11.5,
                                    ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Material(
                    color: AppTheme.paperWhite,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: const BorderSide(color: AppTheme.hairlineBorder),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: SwitchListTile(
                      key: const Key('tv_cast_audio_switch'),
                      dense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 2,
                      ),
                      secondary: Icon(
                        controller.isUsingTvAudio
                            ? Icons.tv
                            : Icons.volume_up_outlined,
                        color: controller.isUsingTvAudio
                            ? AppTheme.vermilion
                            : colorScheme.onSurfaceVariant,
                      ),
                      title: const Text(
                        'Play Gritón Audio on TV',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        !controller.routeAudioToTv
                            ? 'Audio stays on your phone speaker.'
                            : status.tvAudioReady
                                ? 'Playing through TV browser (phone muted to prevent echo).'
                                : 'Click "Enable TV Sound" in the TV browser to move audio to the big screen.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                      ),
                      value: controller.routeAudioToTv,
                      onChanged: (bool value) {
                        HapticFeedback.selectionClick();
                        controller.setRouteAudioToTv(value);
                      },
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Icon(
                        Icons.light_mode_outlined,
                        size: 16,
                        color: colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Screen stays awake automatically while casting.',
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                ],
                FilledButton.icon(
                  key: const Key('tv_cast_toggle_button'),
                  style: status.isRunning
                      ? FilledButton.styleFrom(
                          backgroundColor: AppTheme.linenMat,
                          foregroundColor: AppTheme.deepInk,
                        )
                      : null,
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    controller.toggleTvCast();
                  },
                  icon: Icon(
                    status.isRunning ? Icons.stop_rounded : Icons.cast,
                  ),
                  label: Text(
                    status.isRunning
                        ? 'Stop TV Cast'
                        : 'Start Local TV Cast',
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});

  final TvCastStatus status;

  @override
  Widget build(BuildContext context) {
    final bool hasClients = status.isRunning && status.connectedClients > 0;
    final Color fgColor;
    final Color bgColor;
    final String label;

    if (!status.isRunning) {
      fgColor = AppTheme.warmGraphite;
      bgColor = AppTheme.linenMat;
      label = 'Off';
    } else if (hasClients) {
      fgColor = AppTheme.cobalt;
      bgColor = AppTheme.cobalt.withValues(alpha: 0.12);
      label =
          '${status.connectedClients} ${status.connectedClients == 1 ? 'screen' : 'screens'}';
    } else {
      fgColor = AppTheme.ochreGold;
      bgColor = AppTheme.ochreGold.withValues(alpha: 0.14);
      label = 'Waiting…';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: fgColor,
              fontWeight: FontWeight.w800,
              fontFeatures: AppTheme.tabularFigures,
            ),
      ),
    );
  }
}
