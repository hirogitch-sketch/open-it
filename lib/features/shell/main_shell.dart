import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_theme.dart';
import '../home/home_screen.dart';
import '../library/library_screen.dart';
import '../player/mini_player_bar.dart';
import '../search/search_screen.dart';
import '../settings/settings_screen.dart';
import '../settings/theme_customizer_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  void _showFeedback(String message, {bool isError = false}) {
    final colors = OpenItColors.of(context);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor:
              isError ? const Color(0xFF7F1D1D) : colors.surfaceElevated,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: colors.border),
          ),
          content: Text(
            message,
            style: TextStyle(color: colors.textPrimary),
          ),
        ),
      );
  }

  void _openSettings() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
    );
  }

  void _openThemeStudio() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const ThemeCustomizerScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = OpenItColors.of(context);

    final pages = [
      HomeScreen(
        onOpenThemeStudio: _openThemeStudio,
        onOpenSettings: _openSettings,
        onNavigateToLibrary: () => setState(() => _index = 2),
        onFeedback: _showFeedback,
      ),
      SearchScreen(onFeedback: _showFeedback),
      LibraryScreen(onFeedback: _showFeedback),
    ];

    return Scaffold(
      extendBody: true,
      body: Stack(
        children: [
          // Ambient blue/custom top glow isolated from scroll repaints
          Positioned.fill(
            child: RepaintBoundary(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(-0.4, -0.95),
                      radius: 1.15,
                      colors: [
                        colors.accent.withAlpha(
                          (colors.gradientIntensity * 95).round(),
                        ),
                        colors.background,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: IndexedStack(
              index: _index,
              children: pages
                  .map((page) => RepaintBoundary(child: page))
                  .toList(),
            ),
          ),
          // Persistent Mini-Player floating above bottom navigation
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: RepaintBoundary(
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    MiniPlayerBar(
                      onEmptyTap: () => setState(() => _index = 2),
                    ),
                    _BottomNavBar(
                      selectedIndex: _index,
                      onSelect: (value) => setState(() => _index = value),
                      homeLabel: l10n.tr('nav_home'),
                      searchLabel: l10n.tr('nav_search'),
                      libraryLabel: l10n.tr('nav_library'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BottomNavBar extends StatelessWidget {
  const _BottomNavBar({
    required this.selectedIndex,
    required this.onSelect,
    required this.homeLabel,
    required this.searchLabel,
    required this.libraryLabel,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final String homeLabel;
  final String searchLabel;
  final String libraryLabel;

  @override
  Widget build(BuildContext context) {
    final colors = OpenItColors.of(context);

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
      decoration: BoxDecoration(
        color: colors.surface.withAlpha(242),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: colors.border),
      ),
      child: NavigationBarTheme(
        data: NavigationBarThemeData(
          height: 64,
          backgroundColor: Colors.transparent,
          indicatorColor: colors.accent.withAlpha(54),
          labelTextStyle: WidgetStateProperty.resolveWith((states) {
            final selected = states.contains(WidgetState.selected);
            return TextStyle(
              fontSize: 11.5,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? colors.secondaryAccent : colors.textSecondary,
              height: 1.2,
            );
          }),
          iconTheme: WidgetStateProperty.resolveWith((states) {
            final selected = states.contains(WidgetState.selected);
            return IconThemeData(
              color: selected ? colors.secondaryAccent : colors.textSecondary,
              size: 23,
            );
          }),
        ),
        child: NavigationBar(
          selectedIndex: selectedIndex,
          onDestinationSelected: onSelect,
          elevation: 0,
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.home_outlined),
              selectedIcon: const Icon(Icons.home_rounded),
              label: homeLabel,
            ),
            NavigationDestination(
              icon: const Icon(Icons.search_rounded),
              selectedIcon: const Icon(Icons.search_rounded),
              label: searchLabel,
            ),
            NavigationDestination(
              icon: const Icon(Icons.library_music_outlined),
              selectedIcon: const Icon(Icons.library_music_rounded),
              label: libraryLabel,
            ),
          ],
        ),
      ),
    );
  }
}
