import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/models/eq_preset.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/glass_card.dart';
import '../player/player_controller.dart';
import 'audio_fx_controller.dart';

class EqualizerScreen extends ConsumerWidget {
  const EqualizerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = OpenItColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final fxState = ref.watch(audioFxControllerProvider);
    final fxController = ref.read(audioFxControllerProvider.notifier);
    final equalizer = ref.read(audioHandlerProvider).equalizer;

    const speedPresets = [0.75, 1.0, 1.25, 1.5, 2.0];

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        title: Text(l10n.tr('settings_equalizer')),
        actions: [
          TextButton(
            onPressed: fxController.resetAll,
            child: Text(
              l10n.tr('reset'),
              style: TextStyle(color: colors.secondaryAccent),
            ),
          ),
        ],
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 40),
        children: [
          // Master EQ Card
          GlassCard(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                colors.accent.withAlpha(fxState.eqEnabled ? 72 : 24),
                colors.surface,
              ],
            ),
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                l10n.tr('eq_master_toggle'),
                style: textTheme.titleLarge,
              ),
              subtitle: Text(
                l10n.tr('eq_master_subtitle'),
                style: textTheme.bodySmall,
              ),
              value: fxState.eqEnabled,
              onChanged: fxController.setEqEnabled,
            ),
          ),
          const SizedBox(height: 18),

          // Preset Chips
          Text(l10n.tr('eq_presets'), style: textTheme.titleLarge),
          const SizedBox(height: 10),
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: EqPreset.builtIn.length + 1,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final isCustom = index == EqPreset.builtIn.length;
                final id = isCustom
                    ? EqPreset.customId
                    : EqPreset.builtIn[index].id;
                final label = isCustom
                    ? l10n.tr('eq_preset_custom')
                    : l10n.tr(EqPreset.builtIn[index].labelKey);
                final selected = fxState.presetId == id;

                return ChoiceChip(
                  label: Text(label),
                  selected: selected,
                  onSelected: isCustom
                      ? null
                      : (_) => fxController.selectPreset(id),
                  selectedColor: colors.accent.withAlpha(72),
                  backgroundColor: colors.surface,
                  side: BorderSide(
                    color: selected
                        ? colors.secondaryAccent.withAlpha(150)
                        : colors.border,
                  ),
                  labelStyle: TextStyle(
                    color: selected ? colors.textPrimary : colors.textSecondary,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                  showCheckmark: false,
                );
              },
            ),
          ),
          const SizedBox(height: 16),

          // Equalizer Bands
          if (!Platform.isAndroid)
            GlassCard(
              child: Row(
                children: [
                  Icon(Icons.info_outline_rounded, color: colors.secondaryAccent),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      l10n.tr('eq_android_only_note'),
                      style: textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
            )
          else
            GlassCard(
              child: FutureBuilder<AndroidEqualizerParameters>(
                future: equalizer.parameters,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  if (snapshot.hasError || !snapshot.hasData) {
                    return Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(
                        l10n.tr('eq_unavailable'),
                        style: textTheme.bodyMedium,
                      ),
                    );
                  }

                  final params = snapshot.data!;
                  return Column(
                    children: params.bands.asMap().entries.map((entry) {
                      final i = entry.key;
                      final band = entry.value;
                      return StreamBuilder<double>(
                        stream: band.gainStream,
                        initialData: band.gain,
                        builder: (context, gainSnap) {
                          final currentDb = (gainSnap.data ?? band.gain)
                              .clamp(params.minDecibels, params.maxDecibels);
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 64,
                                  child: Text(
                                    formatFrequencyHz(band.centerFrequency),
                                    style: TextStyle(
                                      color: colors.textPrimary,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Slider(
                                    min: params.minDecibels,
                                    max: params.maxDecibels,
                                    value: currentDb,
                                    onChanged: fxState.eqEnabled
                                        ? (value) =>
                                            fxController.setBandGain(i, value)
                                        : null,
                                  ),
                                ),
                                SizedBox(
                                  width: 54,
                                  child: Text(
                                    '${currentDb >= 0 ? '+' : ''}${currentDb.toStringAsFixed(1)} dB',
                                    textAlign: TextAlign.right,
                                    style: TextStyle(
                                      color: fxState.eqEnabled
                                          ? colors.secondaryAccent
                                          : colors.textSecondary,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      );
                    }).toList(),
                  );
                },
              ),
            ),
          const SizedBox(height: 22),

          // Crossfade / Smooth Transition
          Text(l10n.tr('eq_crossfade_title'), style: textTheme.titleLarge),
          const SizedBox(height: 10),
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      l10n.tr('eq_crossfade_label'),
                      style: textTheme.titleMedium,
                    ),
                    const Spacer(),
                    Text(
                      fxState.crossfadeSeconds == 0
                          ? l10n.tr('eq_off')
                          : '${fxState.crossfadeSeconds}s',
                      style: TextStyle(
                        color: colors.secondaryAccent,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                Slider(
                  min: 0,
                  max: 12,
                  divisions: 12,
                  value: fxState.crossfadeSeconds.toDouble(),
                  onChanged: (v) =>
                      fxController.setCrossfadeSeconds(v.round()),
                ),
                Text(
                  l10n.tr('eq_crossfade_subtitle'),
                  style: textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),

          // Playback Speed
          Text(l10n.tr('eq_speed_title'), style: textTheme.titleLarge),
          const SizedBox(height: 10),
          GlassCard(
            child: Column(
              children: [
                Row(
                  children: [
                    Text(
                      l10n.tr('eq_speed_label'),
                      style: textTheme.titleMedium,
                    ),
                    const Spacer(),
                    Text(
                      '${fxState.playbackSpeed.toStringAsFixed(2)}x',
                      style: TextStyle(
                        color: colors.secondaryAccent,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                Slider(
                  min: 0.5,
                  max: 2.0,
                  divisions: 30,
                  value: fxState.playbackSpeed,
                  onChanged: fxController.setPlaybackSpeed,
                ),
                Wrap(
                  spacing: 8,
                  children: speedPresets.map((sp) {
                    final selected = (fxState.playbackSpeed - sp).abs() < 0.01;
                    return ChoiceChip(
                      label: Text('${sp}x'),
                      selected: selected,
                      onSelected: (_) => fxController.setPlaybackSpeed(sp),
                      selectedColor: colors.accent.withAlpha(64),
                      backgroundColor: colors.surfaceElevated,
                      showCheckmark: false,
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
