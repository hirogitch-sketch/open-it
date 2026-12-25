import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/app_constants.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/brand_logo.dart';
import '../../shared/widgets/glass_card.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  Future<void> _copy(
    BuildContext context,
    String text,
    AppLocalizations l10n,
  ) async {
    final colors = OpenItColors.of(context);
    await Clipboard.setData(ClipboardData(text: text));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: colors.surfaceElevated,
          content: Text(
            l10n.tr('about_copied'),
            style: TextStyle(color: colors.textPrimary),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = OpenItColors.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        title: Text(l10n.tr('settings_section_about')),
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 40),
        children: [
          // App Hero Card
          GlassCard(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 28),
            borderRadius: 24,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                colors.accent.withAlpha(80),
                colors.surface,
              ],
            ),
            child: Column(
              children: [
                const BrandLogo(size: 52, showLabel: false),
                const SizedBox(height: 14),
                Text(
                  AppConstants.appName,
                  style: textTheme.headlineMedium?.copyWith(letterSpacing: 1.4),
                ),
                const SizedBox(height: 6),
                Text(
                  l10n.tr('tagline'),
                  style: textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: colors.accent.withAlpha(50),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: colors.secondaryAccent.withAlpha(120),
                    ),
                  ),
                  child: Text(
                    'v${AppConstants.appVersion} (Build ${AppConstants.appBuildNumber})',
                    style: TextStyle(
                      color: colors.secondaryAccent,
                      fontWeight: FontWeight.w800,
                      fontSize: 12.5,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  l10n.tr('settings_offline_badge'),
                  style: textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),

          // Developer Details Card
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 10),
            child: Text(
              l10n.tr('about_developer_section').toUpperCase(),
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.9,
                color: colors.secondaryAccent,
              ),
            ),
          ),
          GlassCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  leading: _AboutIcon(
                    icon: Icons.person_rounded,
                    color: colors.accent,
                  ),
                  title: Text(
                    l10n.tr('about_developer_name'),
                    style: textTheme.bodySmall,
                  ),
                  subtitle: Text(
                    AppConstants.developerName,
                    style: textTheme.titleMedium,
                  ),
                ),
                const Divider(indent: 68),
                ListTile(
                  leading: _AboutIcon(
                    icon: Icons.work_outline_rounded,
                    color: colors.secondaryAccent,
                  ),
                  title: Text(
                    l10n.tr('about_developer_role'),
                    style: textTheme.bodySmall,
                  ),
                  subtitle: Text(
                    AppConstants.developerRole,
                    style: textTheme.titleMedium,
                  ),
                ),
                const Divider(indent: 68),
                ListTile(
                  leading: _AboutIcon(
                    icon: Icons.mail_outline_rounded,
                    color: colors.accent,
                  ),
                  title: Text(
                    l10n.tr('about_developer_email'),
                    style: textTheme.bodySmall,
                  ),
                  subtitle: Text(
                    AppConstants.developerEmail,
                    style: textTheme.titleMedium,
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.copy_rounded, size: 18),
                    color: colors.textSecondary,
                    onPressed: () =>
                        _copy(context, AppConstants.developerEmail, l10n),
                  ),
                ),
                const Divider(indent: 68),
                ListTile(
                  leading: _AboutIcon(
                    icon: Icons.send_rounded,
                    color: colors.secondaryAccent,
                  ),
                  title: Text(
                    l10n.tr('about_developer_telegram'),
                    style: textTheme.bodySmall,
                  ),
                  subtitle: Text(
                    AppConstants.developerTelegram,
                    style: textTheme.titleMedium,
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.copy_rounded, size: 18),
                    color: colors.textSecondary,
                    onPressed: () =>
                        _copy(context, AppConstants.developerTelegram, l10n),
                  ),
                ),
                const Divider(indent: 68),
                ListTile(
                  leading: _AboutIcon(
                    icon: Icons.code_rounded,
                    color: colors.secondaryAccent,
                  ),
                  title: Text(
                    l10n.tr('about_source_code'),
                    style: textTheme.bodySmall,
                  ),
                  subtitle: Text(
                    AppConstants.developerGithub,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleMedium?.copyWith(fontSize: 13.5),
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.copy_rounded, size: 18),
                    color: colors.textSecondary,
                    onPressed: () =>
                        _copy(context, AppConstants.developerGithub, l10n),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),

          // App Highlights Card
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 10),
            child: Text(
              l10n.tr('about_info_section').toUpperCase(),
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.9,
                color: colors.secondaryAccent,
              ),
            ),
          ),
          GlassCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  dense: true,
                  title: Text(l10n.tr('settings_version'), style: textTheme.bodyMedium),
                  trailing: Text(
                    AppConstants.appVersion,
                    style: textTheme.titleMedium,
                  ),
                ),
                const Divider(indent: 16),
                ListTile(
                  dense: true,
                  title: Text(l10n.tr('about_build'), style: textTheme.bodyMedium),
                  trailing: Text(
                    AppConstants.appBuildNumber,
                    style: textTheme.titleMedium,
                  ),
                ),
                const Divider(indent: 16),
                ListTile(
                  dense: true,
                  title: Text(l10n.tr('about_package_id'), style: textTheme.bodyMedium),
                  trailing: Text(
                    AppConstants.packageId,
                    style: textTheme.bodySmall?.copyWith(
                      color: colors.secondaryAccent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AboutIcon extends StatelessWidget {
  const _AboutIcon({required this.icon, required this.color});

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
