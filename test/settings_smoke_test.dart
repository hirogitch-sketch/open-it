import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:open_it/core/l10n/app_localizations.dart';
import 'package:open_it/core/theme/app_theme.dart';
import 'package:open_it/core/theme/theme_controller.dart';
import 'package:open_it/features/player/open_it_audio_handler.dart';
import 'package:open_it/features/player/player_controller.dart';
import 'package:open_it/features/settings/settings_screen.dart';
import 'package:open_it/features/settings/theme_customizer_screen.dart';

void main() {
  testWidgets('Settings -> Theme Studio -> EN/MY switch without assertion errors',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final handler = OpenItAudioHandler();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          audioHandlerProvider.overrideWithValue(handler),
        ],
        child: Consumer(
          builder: (context, ref, _) {
            final themeSettings = ref.watch(themeControllerProvider);
            final locale = ref.watch(localeProvider);
            return MaterialApp(
              theme: AppTheme.build(themeSettings),
              darkTheme: AppTheme.build(themeSettings),
              themeMode: ThemeMode.dark,
              locale: locale,
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: const [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              home: Builder(
                builder: (ctx) => Scaffold(
                  body: Center(
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.of(ctx).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const SettingsScreen(),
                          ),
                        );
                      },
                      child: const Text('OPEN_SETTINGS'),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Open SettingsScreen
    await tester.tap(find.text('OPEN_SETTINGS'));
    await tester.pumpAndSettle();

    // Switch EN -> MY -> EN
    await tester.tap(find.text('MY'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('EN'));
    await tester.pumpAndSettle();

    // Open Theme Studio
    await tester.tap(find.byIcon(Icons.palette_rounded));
    await tester.pumpAndSettle();

    // Tap a preset & AMOLED switch
    await tester.tap(find.text('Ocean Cyan'));
    await tester.pumpAndSettle();

    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Switch).first);
    await tester.pumpAndSettle();

    // Pop back to Settings and home
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.byType(ThemeCustomizerScreen), findsNothing);
  });
}
