import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:open_it/app.dart';
import 'package:open_it/core/l10n/app_localizations.dart';
import 'package:open_it/features/player/open_it_audio_handler.dart';
import 'package:open_it/features/player/player_controller.dart';
import 'package:open_it/features/settings/theme_customizer_screen.dart';

void main() {
  testWidgets(
      'Full OpenItApp flow: Home -> Settings -> EN/MY -> Theme Studio -> back',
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
        child: const OpenItApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Open Theme Studio directly from HomeScreen
    await tester.tap(find.byIcon(Icons.palette_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ocean Cyan'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Open SettingsScreen from HomeScreen
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();

    // Switch EN -> MY -> EN while MainShell is mounted underneath
    await tester.tap(find.text('MY'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('EN'));
    await tester.pumpAndSettle();

    // Open Theme Studio from SettingsScreen and change preset + custom swatch + AMOLED
    await tester.tap(find.byIcon(Icons.palette_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Royal Indigo'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, -650));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Switch).first);
    await tester.pumpAndSettle();

    // Pop back to Settings and Home
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Switch bottom nav tabs
    await tester.tap(find.text('Search'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Library'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();

    expect(find.byType(ThemeCustomizerScreen), findsNothing);
  });
}
