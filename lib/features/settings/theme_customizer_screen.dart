import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/theme_controller.dart';
import '../../core/theme/theme_preset.dart';
import '../../shared/widgets/glass_card.dart';

class ThemeCustomizerScreen extends ConsumerStatefulWidget {
  const ThemeCustomizerScreen({super.key});

  @override
  ConsumerState<ThemeCustomizerScreen> createState() =>
      _ThemeCustomizerScreenState();
}

class _ThemeCustomizerScreenState extends ConsumerState<ThemeCustomizerScreen> {
  final TextEditingController _hexController = TextEditingController();

  @override
  void dispose() {
    _hexController.dispose();
    super.dispose();
  }

  void _applyHexColor(
    ThemeController controller,
    AppLocalizations l10n,
    OpenItColors colors,
  ) {
    final cleaned = _hexController.text.replaceAll('#', '').trim();
    if (!RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(cleaned)) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: colors.surfaceElevated,
            content: Text(
              l10n.tr('theme_invalid_hex'),
              style: TextStyle(color: colors.textPrimary),
            ),
          ),
        );
      return;
    }
    final value = int.parse('FF$cleaned', radix: 16);
    controller.setCustomAccent(Color(value));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = OpenItColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final settings = ref.watch(themeControllerProvider);
    final controller = ref.read(themeControllerProvider.notifier);
    final activeHsl = HSLColor.fromColor(settings.activeAccent);

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        title: Text(l10n.tr('theme_title')),
        actions: [
          TextButton(
            onPressed: controller.resetToDefault,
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
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 40),
        children: [
          // Live Player Preview Card
          GlassCard(
            padding: const EdgeInsets.all(20),
            borderRadius: 24,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                colors.accent.withAlpha((settings.gradientIntensity * 140).round()),
                colors.surface,
                colors.background,
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.tr('theme_preview_label'),
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.0,
                    color: colors.secondaryAccent,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [colors.secondaryAccent, colors.accent],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: colors.accent.withAlpha(110),
                            blurRadius: 18,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.music_note_rounded,
                        color: Colors.white,
                        size: 32,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.tr('theme_preview_track'),
                            style: textTheme.titleLarge,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            l10n.tr('theme_preview_artist'),
                            style: textTheme.bodySmall,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: colors.accent,
                      ),
                      child: const Icon(
                        Icons.pause_rounded,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: 0.62,
                    minHeight: 5,
                    backgroundColor: Colors.white.withAlpha(32),
                    valueColor: AlwaysStoppedAnimation<Color>(colors.secondaryAccent),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Theme Presets
          Text(l10n.tr('theme_presets'), style: textTheme.titleLarge),
          const SizedBox(height: 12),
          ...ThemePreset.all.map((preset) {
            final isSelected =
                !settings.useCustomAccent && settings.presetId == preset.id;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: GlassCard(
                borderRadius: 16,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                onTap: () => controller.selectPreset(preset.id),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        gradient: LinearGradient(
                          colors: [preset.background, preset.accent],
                          begin: Alignment.bottomLeft,
                          end: Alignment.topRight,
                        ),
                        border: Border.all(
                          color: preset.secondaryAccent.withAlpha(140),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        l10n.tr(preset.labelKey),
                        style: textTheme.titleMedium,
                      ),
                    ),
                    if (isSelected)
                      Icon(
                        Icons.check_circle_rounded,
                        color: colors.secondaryAccent,
                      )
                    else
                      Icon(
                        Icons.circle_outlined,
                        color: colors.textSecondary.withAlpha(120),
                      ),
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: 16),

          // Custom Accent Color Swatches
          Text(l10n.tr('theme_custom_accent'), style: textTheme.titleLarge),
          const SizedBox(height: 4),
          Text(
            l10n.tr('theme_custom_accent_subtitle'),
            style: textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          GlassCard(
            child: Wrap(
              spacing: 12,
              runSpacing: 12,
              children: ThemePreset.customAccentPalette.map((swatch) {
                final selected = settings.useCustomAccent &&
                    settings.customAccent == swatch;
                return InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: () => controller.setCustomAccent(swatch),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: swatch,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: selected
                            ? Colors.white
                            : Colors.white.withAlpha(45),
                        width: selected ? 3 : 1,
                      ),
                      boxShadow: selected
                          ? [
                              BoxShadow(
                                color: swatch.withAlpha(160),
                                blurRadius: 12,
                              ),
                            ]
                          : null,
                    ),
                    child: selected
                        ? const Icon(
                            Icons.check_rounded,
                            color: Colors.white,
                            size: 20,
                          )
                        : null,
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 12),
          // Freeform Hue slider + Hex color input
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.tr('theme_hex_label'), style: textTheme.titleMedium),
                const SizedBox(height: 8),
                Slider(
                  value: activeHsl.hue.clamp(0.0, 360.0),
                  min: 0.0,
                  max: 360.0,
                  onChanged: (hue) {
                    final color = HSLColor.fromAHSL(1.0, hue, 0.85, 0.56)
                        .toColor();
                    controller.setCustomAccent(color);
                  },
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _hexController,
                        textCapitalization: TextCapitalization.characters,
                        decoration: const InputDecoration(
                          prefixText: '# ',
                          hintText: '3B82F6',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    FilledButton(
                      onPressed: () =>
                          _applyHexColor(controller, l10n, colors),
                      child: Text(l10n.tr('theme_apply_hex')),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // AMOLED & Ambient Glow controls
          GlassCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Column(
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    l10n.tr('theme_amoled'),
                    style: textTheme.titleMedium,
                  ),
                  subtitle: Text(
                    l10n.tr('theme_amoled_subtitle'),
                    style: textTheme.bodySmall,
                  ),
                  value: settings.amoledMode,
                  onChanged: controller.setAmoledMode,
                ),
                const Divider(),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Text(
                      l10n.tr('theme_gradient_intensity'),
                      style: textTheme.titleMedium,
                    ),
                    const Spacer(),
                    Text(
                      '${(settings.gradientIntensity * 100).round()}%',
                      style: TextStyle(
                        color: colors.secondaryAccent,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                Slider(
                  value: settings.gradientIntensity,
                  min: 0.0,
                  max: 1.0,
                  onChanged: controller.setGradientIntensity,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
