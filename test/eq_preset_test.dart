import 'package:flutter_test/flutter_test.dart';

import 'package:open_it/core/models/eq_preset.dart';

void main() {
  test('EqPreset maps normalized gains across different device band counts', () {
    final bass = EqPreset.byId('bass_boost');
    final fiveBands = bass.gainsForDevice(
      bandCount: 5,
      minDb: -15.0,
      maxDb: 15.0,
    );
    expect(fiveBands.length, 5);
    expect(fiveBands.first, closeTo(11.25, 0.01));
    expect(fiveBands[2], closeTo(0.0, 0.01));

    final tenBands = bass.gainsForDevice(
      bandCount: 10,
      minDb: -10.0,
      maxDb: 10.0,
    );
    expect(tenBands.length, 10);
    for (final g in tenBands) {
      expect(g, inInclusiveRange(-10.0, 10.0));
    }
  });

  test('formatFrequencyHz formats Hz and kHz cleanly', () {
    expect(formatFrequencyHz(60), '60 Hz');
    expect(formatFrequencyHz(230), '230 Hz');
    expect(formatFrequencyHz(1000), '1 kHz');
    expect(formatFrequencyHz(3600), '3.6 kHz');
  });
}
