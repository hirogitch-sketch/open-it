import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:open_it/core/l10n/app_localizations.dart';
import 'package:open_it/core/l10n/en.dart';
import 'package:open_it/core/l10n/my.dart';

void main() {
  test('Burmese dictionary contains every English localization key', () {
    for (final key in enStrings.keys) {
      expect(
        myStrings.containsKey(key),
        isTrue,
        reason: 'Missing Burmese translation for key: $key',
      );
      expect(
        myStrings[key]!.trim().isNotEmpty,
        isTrue,
        reason: 'Empty Burmese translation for key: $key',
      );
    }
  });

  test('AppLocalizations resolves English and Burmese strings', () {
    const en = AppLocalizations(Locale('en'));
    const my = AppLocalizations(Locale('my'));

    expect(en.tr('app_name'), 'OPEN IT');
    expect(my.tr('app_name'), 'OPEN IT');
    expect(my.isBurmese, isTrue);
    expect(my.tr('nav_home'), isNot(equals(en.tr('nav_home'))));
  });
}
