import 'package:flutter_test/flutter_test.dart';

import 'package:open_it/core/utils/lrc_parser.dart';

void main() {
  test('LrcParser parses synced timestamps, multiple tags, offset, and Burmese text',
      () {
    const sample = '''
[ar:OPEN IT Studio]
[offset:500]
[00:05.00]First line
[00:10.50][00:25.00]ညအချိန် တေးသံ
[00:18.250]Third line
''';

    final parsed = LrcParser.parse(sample);
    expect(parsed.isSynced, isTrue);
    expect(parsed.embeddedOffsetMs, 500);
    expect(parsed.lines.length, 4);
    expect(parsed.lines[0].text, 'First line');
    expect(parsed.lines[1].text, 'ညအချိန် တေးသံ');
    expect(parsed.lines[2].timestamp, const Duration(seconds: 18, milliseconds: 250));
    expect(parsed.lines[3].timestamp, const Duration(seconds: 25));

    expect(
      LrcParser.findActiveLineIndex(parsed.lines, const Duration(seconds: 4)),
      -1,
    );
    expect(
      LrcParser.findActiveLineIndex(parsed.lines, const Duration(seconds: 12)),
      1,
    );
    expect(
      LrcParser.findActiveLineIndex(
        parsed.lines,
        const Duration(milliseconds: 10000),
        offsetMs: 600,
      ),
      1,
    );
  });

  test('LrcParser falls back to plain-text lines when unsynced', () {
    const plain = '''
Line one
Line two
''';
    final parsed = LrcParser.parse(plain);
    expect(parsed.isSynced, isFalse);
    expect(parsed.lines.length, 2);
    expect(parsed.lines.first.timestamp, isNull);
  });
}
