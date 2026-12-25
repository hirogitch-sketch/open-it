import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_constants.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/services/backup_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/theme_controller.dart';
import '../../core/utils/formatters.dart';
import '../../shared/widgets/glass_card.dart';
import '../audio_fx/audio_fx_controller.dart';
import '../audio_fx/equalizer_screen.dart';
import '../library/library_controller.dart';
import '../player/player_controller.dart';
import '../player/sleep_timer_controller.dart';
import '../playlists/playlist_controller.dart';
import 'about_screen.dart';
import 'theme_customizer_screen.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  void _showWatchedFoldersDialog(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
  ) {
    final colors = OpenItColors.of(context);
    showDialog<void>(
      context: context,
      builder: (dialogCtx) {
        return Consumer(
          builder: (context, ref, _) {
            final libraryState = ref.watch(libraryControllerProvider);
            final library = ref.read(libraryControllerProvider.notifier);
            return AlertDialog(
              backgroundColor: colors.surface,
              title: Text(l10n.tr('settings_scan_folders')),
              content: SizedBox(
                width: double.maxFinite,
                child: libraryState.watchedFolders.isEmpty
                    ? Text(l10n.tr('watched_folders_empty'))
                    : ListView.builder(
                        shrinkWrap: true,
                        itemCount: libraryState.watchedFolders.length,
                        itemBuilder: (context, index) {
                          final folder = libraryState.watchedFolders[index];
                          return ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(
                              Icons.folder_rounded,
                              color: colors.secondaryAccent,
                            ),
                            title: Text(
                              folder,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12.5),
                            ),
                            trailing: IconButton(
                              icon: const Icon(Icons.delete_outline_rounded, size: 19),
                              onPressed: () => library.removeWatchedFolder(folder),
                            ),
                          );
                        },
                      ),
              ),
              actions: [
                TextButton(
                  onPressed: () async {
                    Navigator.of(dialogCtx).pop();
                    final res = await library.scanWatchedAndDefaultFolders();
                    if (res != null && context.mounted) {
                      _showMessage(
                        context,
                        l10n.tr(res.key).replaceAll('{n}', '${res.count}'),
                      );
                    }
                  },
                  child: Text(l10n.tr('rescan_all')),
                ),
                FilledButton(
                  onPressed: () async {
                    Navigator.of(dialogCtx).pop();
                    final res = await library.pickAndScanFolder();
                    if (res != null && context.mounted) {
                      _showMessage(
                        context,
                        l10n.tr(res.key).replaceAll('{n}', '${res.count}'),
                      );
                    }
                  },
                  child: Text(l10n.tr('add_folder')),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showMessage(BuildContext context, String message) {
    final colors = OpenItColors.of(context);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: colors.surfaceElevated,
          content: Text(message, style: TextStyle(color: colors.textPrimary)),
        ),
      );
  }

  BackupService _backupService(WidgetRef ref) {
    return BackupService(
      trackRepository: ref.read(trackRepositoryProvider),
      playlistRepository: ref.read(playlistRepositoryProvider),
      prefs: ref.read(sharedPreferencesProvider),
    );
  }

  Future<void> _handleExportBackup(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
  ) async {
    final result = await _backupService(ref).exportToFile();
    if (!context.mounted || result.cancelled) return;
    _showMessage(
      context,
      result.success
          ? l10n
              .tr('backup_export_ok')
              .replaceAll('{n}', '${result.playlistsCount}')
          : l10n.tr('backup_error'),
    );
  }

  Future<void> _handleImportBackup(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
  ) async {
    final result = await _backupService(ref).importFromFile();
    if (!context.mounted || result.cancelled) return;
    if (result.success) {
      await ref.read(libraryControllerProvider.notifier).refresh();
      await ref.read(playlistControllerProvider.notifier).refresh();
    }
    if (!context.mounted) return;
    _showMessage(
      context,
      result.success
          ? l10n
              .tr('backup_import_ok')
              .replaceAll('{p}', '${result.playlistsCount}')
              .replaceAll('{l}', '${result.likedCount}')
          : l10n.tr('backup_error'),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = OpenItColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final themeSettings = ref.watch(themeControllerProvider);
    final libraryState = ref.watch(libraryControllerProvider);
    final library = ref.read(libraryControllerProvider.notifier);
    final sessionStore = ref.watch(sessionStoreProvider);
    final sleepTimer = ref.watch(sleepTimerProvider);
    final audioFx = ref.watch(audioFxControllerProvider);
    final locale = ref.watch(localeProvider);

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        title: Text(l10n.tr('settings_title')),
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 40),
        children: [
          _SectionHeader(label: l10n.tr('settings_section_appearance')),
          GlassCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  leading: _IconBadge(
                    icon: Icons.palette_rounded,
                    color: colors.accent,
                  ),
                  title: Text(
                    l10n.tr('settings_theme'),
                    style: textTheme.titleMedium,
                  ),
                  subtitle: Text(
                    '${l10n.tr(themeSettings.preset.labelKey)}'
                    '${themeSettings.amoledMode ? ' • AMOLED' : ''}',
                    style: textTheme.bodySmall,
                  ),
                  trailing: Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: themeSettings.activeAccent,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white.withAlpha(110), width: 2),
                    ),
                  ),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const ThemeCustomizerScreen(),
                      ),
                    );
                  },
                ),
                const Divider(indent: 68),
                ListTile(
                  leading: _IconBadge(
                    icon: Icons.translate_rounded,
                    color: colors.secondaryAccent,
                  ),
                  title: Text(
                    l10n.tr('settings_language'),
                    style: textTheme.titleMedium,
                  ),
                  subtitle: Text(
                    locale.languageCode == 'my'
                        ? l10n.tr('settings_language_my')
                        : l10n.tr('settings_language_en'),
                    style: textTheme.bodySmall,
                  ),
                  trailing: SegmentedButton<String>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment<String>(value: 'en', label: Text('EN')),
                      ButtonSegment<String>(value: 'my', label: Text('MY')),
                    ],
                    selected: {locale.languageCode},
                    onSelectionChanged: (selection) {
                      final code = selection.first;
                      ref.read(localeProvider.notifier).setLocale(Locale(code));
                    },
                    style: ButtonStyle(
                      visualDensity: VisualDensity.compact,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      backgroundColor: WidgetStateProperty.resolveWith((states) {
                        if (states.contains(WidgetState.selected)) {
                          return colors.accent;
                        }
                        return colors.surfaceElevated;
                      }),
                      foregroundColor: WidgetStateProperty.resolveWith((states) {
                        if (states.contains(WidgetState.selected)) {
                          return Colors.white;
                        }
                        return colors.textSecondary;
                      }),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),

          _SectionHeader(label: l10n.tr('settings_section_library')),
          GlassCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  leading: _IconBadge(
                    icon: Icons.create_new_folder_rounded,
                    color: colors.accent,
                  ),
                  title: Text(
                    l10n.tr('settings_scan_folders'),
                    style: textTheme.titleMedium,
                  ),
                  subtitle: Text(
                    l10n.tr('settings_scan_folders_subtitle'),
                    style: textTheme.bodySmall,
                  ),
                  trailing: Icon(Icons.chevron_right_rounded, color: colors.textSecondary),
                  onTap: () => _showWatchedFoldersDialog(context, ref, l10n),
                ),
                const Divider(indent: 68),
                ListTile(
                  leading: _IconBadge(
                    icon: Icons.autorenew_rounded,
                    color: colors.secondaryAccent,
                  ),
                  title: Text(
                    l10n.tr('settings_auto_scan'),
                    style: textTheme.titleMedium,
                  ),
                  subtitle: Text(
                    l10n.tr('settings_auto_scan_subtitle'),
                    style: textTheme.bodySmall,
                  ),
                  trailing: Switch(
                    value: libraryState.autoScanOnLaunch,
                    onChanged: library.toggleAutoScanOnLaunch,
                  ),
                ),
                const Divider(indent: 68),
                ListTile(
                  leading: _IconBadge(
                    icon: Icons.timelapse_rounded,
                    color: colors.secondaryAccent,
                  ),
                  title: Text(
                    l10n.tr('settings_min_duration'),
                    style: textTheme.titleMedium,
                  ),
                  subtitle: Text(
                    l10n.tr('settings_min_duration_subtitle'),
                    style: textTheme.bodySmall,
                  ),
                  trailing: Switch(
                    value: libraryState.skipShortClips,
                    onChanged: library.toggleSkipShortClips,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),

          _SectionHeader(label: l10n.tr('settings_section_audio')),
          GlassCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  leading: _IconBadge(
                    icon: Icons.history_rounded,
                    color: colors.accent,
                  ),
                  title: Text(
                    l10n.tr('settings_resume_session'),
                    style: textTheme.titleMedium,
                  ),
                  subtitle: Text(
                    l10n.tr('settings_resume_session_subtitle'),
                    style: textTheme.bodySmall,
                  ),
                  trailing: StatefulBuilder(
                    builder: (context, setLocalState) {
                      return Switch(
                        value: sessionStore.isResumeEnabled,
                        onChanged: (value) async {
                          await sessionStore.setResumeEnabled(value);
                          setLocalState(() {});
                        },
                      );
                    },
                  ),
                ),
                const Divider(indent: 68),
                ListTile(
                  leading: _IconBadge(
                    icon: Icons.equalizer_rounded,
                    color: colors.secondaryAccent,
                  ),
                  title: Text(
                    l10n.tr('settings_equalizer'),
                    style: textTheme.titleMedium,
                  ),
                  subtitle: Text(
                    audioFx.eqEnabled
                        ? '${l10n.tr('eq_preset_${audioFx.presetId}')} • ${audioFx.playbackSpeed.toStringAsFixed(2)}x'
                        : l10n.tr('settings_equalizer_subtitle'),
                    style: textTheme.bodySmall,
                  ),
                  trailing: Icon(Icons.chevron_right_rounded, color: colors.textSecondary),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const EqualizerScreen(),
                      ),
                    );
                  },
                ),
                const Divider(indent: 68),
                ListTile(
                  leading: _IconBadge(
                    icon: Icons.bedtime_rounded,
                    color: colors.secondaryAccent,
                  ),
                  title: Text(
                    l10n.tr('settings_sleep_timer'),
                    style: textTheme.titleMedium,
                  ),
                  subtitle: Text(
                    sleepTimer.isActive
                        ? (sleepTimer.endOfTrack
                            ? l10n.tr('sleep_end_of_track')
                            : formatDuration(sleepTimer.remaining!))
                        : l10n.tr('settings_sleep_timer_subtitle'),
                    style: textTheme.bodySmall,
                  ),
                  trailing: Icon(Icons.chevron_right_rounded, color: colors.textSecondary),
                  onTap: () => showSleepTimerSheet(context, ref),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),

          _SectionHeader(label: l10n.tr('settings_section_backup')),
          GlassCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  leading: _IconBadge(
                    icon: Icons.upload_rounded,
                    color: colors.accent,
                  ),
                  title: Text(
                    l10n.tr('backup_export'),
                    style: textTheme.titleMedium,
                  ),
                  subtitle: Text(
                    l10n.tr('backup_export_subtitle'),
                    style: textTheme.bodySmall,
                  ),
                  trailing: Icon(
                    Icons.chevron_right_rounded,
                    color: colors.textSecondary,
                  ),
                  onTap: () => _handleExportBackup(context, ref, l10n),
                ),
                const Divider(indent: 68),
                ListTile(
                  leading: _IconBadge(
                    icon: Icons.download_rounded,
                    color: colors.secondaryAccent,
                  ),
                  title: Text(
                    l10n.tr('backup_import'),
                    style: textTheme.titleMedium,
                  ),
                  subtitle: Text(
                    l10n.tr('backup_import_subtitle'),
                    style: textTheme.bodySmall,
                  ),
                  trailing: Icon(
                    Icons.chevron_right_rounded,
                    color: colors.textSecondary,
                  ),
                  onTap: () => _handleImportBackup(context, ref, l10n),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),

          _SectionHeader(label: l10n.tr('settings_section_about')),
          GlassCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const AboutScreen(),
                ),
              );
            },
            child: Row(
              children: [
                _IconBadge(
                  icon: Icons.info_outline_rounded,
                  color: colors.accent,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${AppConstants.appName} v${AppConstants.appVersion} (${AppConstants.appBuildNumber})',
                        style: textTheme.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${AppConstants.developerName} • ${l10n.tr('settings_offline_badge')}',
                        style: textTheme.bodySmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: colors.textSecondary,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = OpenItColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 10),
      child: Text(
        label.toUpperCase(),
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.9,
          color: colors.secondaryAccent,
        ),
      ),
    );
  }
}

class _IconBadge extends StatelessWidget {
  const _IconBadge({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: color.withAlpha(38),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, color: color, size: 20),
    );
  }
}
