import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../core/game_controller.dart';
import '../../services/tv_cast_server.dart';
import '../../theme/app_theme.dart';
import '../../widgets/qr_code_widget.dart';

/// Shows the **Cast & Party Play** modal bottom sheet for broadcasting the live
/// Gritón display to any TV/laptop browser and letting guests join with
/// zero-install browser Tablas via QR code.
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
    final themeColors = LoteriaThemeColors.of(context);

    return ListenableBuilder(
      listenable: controller,
      builder: (BuildContext context, _) {
        final status = controller.tvCastStatus.value;
        final primaryUrl = status.primaryUrl;
        final localhostUrl = status.localhostUrl;
        final partyJoinUrl = status.partyJoinUrl;
        final roomCode = status.roomCode;
        final showSecondaryLocalhost =
            localhostUrl != null && localhostUrl != primaryUrl;

        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: Column(
              key: const Key('tv_cast_sheet'),
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      status.isRunning
                          ? Icons.present_to_all
                          : Icons.present_to_all_outlined,
                      color: status.isRunning
                          ? themeColors.accent
                          : colorScheme.primary,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Big Screen & Party Play',
                        style: AppTheme.displaySerif(context, fontSize: 22),
                      ),
                    ),
                    _StatusBadge(status: status),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Share the Gritón on a laptop, tablet, or desktop browser, or '
                  'let friends scan the QR code to play their own 4×4 Tabla '
                  'right in Safari or Chrome—no app install needed.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                ),
                const SizedBox(height: 16),
                if (status.errorMessage != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: themeColors.accent.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: themeColors.accent.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Text(
                      status.errorMessage!,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: themeColors.accent,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
                if (status.isRunning && primaryUrl != null) ...[
                  if (partyJoinUrl != null && roomCode != null) ...[
                    Container(
                      key: const Key('party_play_qr_card'),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: themeColors.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: themeColors.secondaryAccent
                              .withValues(alpha: 0.7),
                          width: 1.5,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    border: Border.all(
                                      color: themeColors.border,
                                    ),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: QrCodeWidget(
                                    key: const Key('party_play_qr_widget'),
                                    data: partyJoinUrl,
                                    size: 132,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'SCAN TO PLAY TABLA',
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelSmall
                                          ?.copyWith(
                                            color: themeColors.accent,
                                            letterSpacing: 0.8,
                                            fontWeight: FontWeight.w800,
                                          ),
                                    ),
                                    const SizedBox(height: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: themeColors.mat,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        'Code: $roomCode',
                                        key: const Key('party_room_code_text'),
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleSmall
                                            ?.copyWith(
                                              fontFamily: 'monospace',
                                              fontWeight: FontWeight.w800,
                                              letterSpacing: 1.4,
                                              color: themeColors.ink,
                                            ),
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      'Guests play your active deck '
                                      '(${controller.activeDeckTheme.displayName}) '
                                      'with live ¡Lotería! validation.',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                            color: colorScheme.onSurfaceVariant,
                                          ),
                                    ),
                                    const SizedBox(height: 4),
                                    TextButton.icon(
                                      key: const Key('party_copy_url_button'),
                                      style: TextButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                        ),
                                        visualDensity: VisualDensity.compact,
                                      ),
                                      onPressed: () =>
                                          _copyUrl(context, partyJoinUrl),
                                      icon: const Icon(
                                        Icons.copy_rounded,
                                        size: 16,
                                      ),
                                      label: const Text('Copy Join Link'),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          const Divider(height: 1),
                          const SizedBox(height: 10),
                          Column(
                            key: const Key('party_players_roster'),
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                status.hostIsPlaying
                                    ? 'PLAYERS (${status.totalPlayerCount} • You + ${status.connectedPlayerCount} ${status.connectedPlayerCount == 1 ? 'guest' : 'guests'})'
                                    : 'JOINED PLAYERS (${status.connectedPlayerCount})',
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall
                                    ?.copyWith(
                                      color: colorScheme.onSurfaceVariant,
                                      letterSpacing: 0.7,
                                      fontWeight: FontWeight.w800,
                                    ),
                              ),
                              const SizedBox(height: 6),
                              if (!status.hostIsPlaying &&
                                  status.connectedPlayers.isEmpty)
                                Text(
                                  'Waiting for players to scan the QR code…',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                        color: colorScheme.onSurfaceVariant,
                                      ),
                                )
                              else
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: [
                                    if (status.hostIsPlaying)
                                      Chip(
                                        visualDensity: VisualDensity.compact,
                                        avatar: Icon(
                                          Icons.person,
                                          size: 16,
                                          color: colorScheme.primary,
                                        ),
                                        label: const Text('You (Host)'),
                                      ),
                                    for (final player
                                        in status.connectedPlayers)
                                      Chip(
                                        visualDensity: VisualDensity.compact,
                                        avatar: const Icon(
                                          Icons.person_outline,
                                          size: 16,
                                        ),
                                        label: Text(player.name),
                                      ),
                                  ],
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Material(
                      color: themeColors.surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(color: themeColors.border),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: SwitchListTile(
                        key: const Key('host_is_playing_switch'),
                        dense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 2,
                        ),
                        secondary: Icon(
                          controller.hostIsPlaying
                              ? Icons.grid_view_rounded
                              : Icons.campaign_outlined,
                          color: controller.hostIsPlaying
                              ? colorScheme.primary
                              : colorScheme.onSurfaceVariant,
                        ),
                        title: const Text(
                          'Host is Playing',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          controller.hostIsPlaying
                              ? 'Counts you (+1) in the player total alongside guests.'
                              : 'Gritón-only mode — only joined guests are counted.',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                        ),
                        value: controller.hostIsPlaying,
                        onChanged: (bool value) {
                          HapticFeedback.selectionClick();
                          controller.setHostIsPlaying(value);
                        },
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  Container(
                    padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
                    decoration: BoxDecoration(
                      color: themeColors.mat.withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: themeColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'OPTIONAL: OPEN ON BIG SCREEN BROWSER',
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
                                      color: themeColors.ink,
                                    ),
                              ),
                            ),
                            IconButton(
                              key: const Key('tv_cast_copy_button'),
                              tooltip: 'Copy Display URL',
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
                            'Local preview mode (open in your Mac browser). On a physical phone over Wi-Fi, this automatically serves your LAN IP to nearby browsers and phones.',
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
                            ? Icons.desktop_windows_outlined
                            : Icons.volume_up_outlined,
                        color: controller.isUsingTvAudio
                            ? themeColors.accent
                            : colorScheme.onSurfaceVariant,
                      ),
                      title: const Text(
                        'Play Gritón Audio on Big Screen',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        !controller.routeAudioToTv
                            ? 'Audio stays on your phone speaker.'
                            : status.tvAudioReady
                                ? 'Playing through big screen browser (phone muted to prevent echo).'
                                : 'Click "Enable Screen Sound" in the browser display to move audio to the big screen.',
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
                          'Screen stays awake automatically while hosting.',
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
                          backgroundColor: themeColors.mat,
                          foregroundColor: themeColors.ink,
                        )
                      : null,
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    controller.toggleTvCast();
                  },
                  icon: Icon(
                    status.isRunning
                        ? Icons.stop_rounded
                        : Icons.present_to_all_outlined,
                  ),
                  label: Text(
                    status.isRunning
                        ? 'Stop Big Screen & Party Play'
                        : 'Start Big Screen & Party Play',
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
    final themeColors = LoteriaThemeColors.of(context);
    final bool hasActivity = status.isRunning &&
        (status.tvClientCount > 0 || status.totalPlayerCount > 0);
    final Color fgColor;
    final Color bgColor;
    final String label;

    if (!status.isRunning) {
      fgColor = themeColors.mutedInk;
      bgColor = themeColors.mat;
      label = 'Off';
    } else if (hasActivity) {
      fgColor = themeColors.accent;
      bgColor = themeColors.accent.withValues(alpha: 0.14);
      final parts = <String>[
        if (status.tvClientCount > 0)
          '${status.tvClientCount} ${status.tvClientCount == 1 ? 'screen' : 'screens'}',
        if (status.totalPlayerCount > 0)
          '${status.totalPlayerCount} ${status.totalPlayerCount == 1 ? 'player' : 'players'}',
      ];
      label = parts.join(' • ');
    } else {
      fgColor = themeColors.secondaryAccent;
      bgColor = themeColors.secondaryAccent.withValues(alpha: 0.16);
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
