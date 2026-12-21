import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mabu_workout/data/app_database.dart';
import 'package:mabu_workout/data/session_repository.dart';
import 'package:mabu_workout/ui/theme.dart';
import 'package:mabu_workout/ui/timer_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:yaml/yaml.dart';

import 'support/fakes.dart';

/// The glyphs the app draws as 馬步: 馬 U+99AC, 步 U+6B65.
const _mabu = '\u99AC\u6B65';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
  });

  test('the bundled CJK subset carries both 馬步 glyphs', () {
    final file = File('assets/fonts/MabuCJK-Subset.ttf');
    expect(file.existsSync(), isTrue, reason: 'the CJK subset is bundled');

    // Read the cmap format 4 / 12 subtables straight out of the TTF so the
    // test needs no font library: find every codepoint the font maps.
    final bytes = file.readAsBytesSync();
    final codepoints = _cmapCodepoints(bytes);

    expect(codepoints, contains(0x99AC), reason: '馬');
    expect(codepoints, contains(0x6B65), reason: '步');
    // A subset, not the 25 MB font it was cut from.
    expect(file.lengthSync(), lessThan(50000));
  });

  test('the MabuCJK family is declared in pubspec', () {
    final spec = loadYaml(File('pubspec.yaml').readAsStringSync()) as Map;
    final fonts = (spec['flutter'] as Map)['fonts'] as List;
    final families = {
      for (final family in fonts) (family as Map)['family'] as String,
    };

    expect(families, containsAll(['SourceSerif4', 'NotoSans', 'MabuCJK']));
    // The Latin families load before the CJK subset, and the seal's fallback
    // chain ends in MabuCJK so 馬步 never renders as tofu.
    expect(
      families.toList().indexOf('MabuCJK'),
      greaterThan(families.toList().indexOf('SourceSerif4')),
    );
  });

  test(
    'the stance shadow is a square RGBA icon bundled under assets/images',
    () {
      final file = File('assets/images/mabu-stance.png');
      expect(file.existsSync(), isTrue);
      final bytes = file.readAsBytesSync();
      expect(bytes.sublist(0, 8), [137, 80, 78, 71, 13, 10, 26, 10]);
      // PNG IHDR: 8-byte signature, 4-byte length, 4-byte type, then w/h.
      int u32(int at) =>
          (bytes[at] << 24) |
          (bytes[at + 1] << 16) |
          (bytes[at + 2] << 8) |
          bytes[at + 3];
      expect(u32(16), 512);
      expect(u32(20), 512);
      expect(bytes[25], 6, reason: 'RGBA with a transparent background');
      expect(file.lengthSync(), lessThan(100 * 1024));
    },
  );

  test('guide schemas are bundled PNGs with expected sizes', () {
    ({int width, int height}) pngSize(String path) {
      final bytes = File(path).readAsBytesSync();
      expect(bytes.sublist(0, 8), [137, 80, 78, 71, 13, 10, 26, 10]);
      int u32(int at) =>
          (bytes[at] << 24) |
          (bytes[at + 1] << 16) |
          (bytes[at + 2] << 8) |
          bytes[at + 3];
      return (width: u32(16), height: u32(20));
    }

    expect(pngSize('assets/images/guide-alignment.png'), (
      width: 1024,
      height: 768,
    ));
    expect(pngSize('assets/images/guide-knee-check.png'), (
      width: 1024,
      height: 512,
    ));
    expect(pngSize('assets/images/guide-levels.png'), (
      width: 1024,
      height: 640,
    ));
  });

  test('launcher, themed and notification icons carry the stance layers', () {
    ({int width, int height, int colorType}) pngInfo(String path) {
      final bytes = File(path).readAsBytesSync();
      expect(bytes.sublist(0, 8), [137, 80, 78, 71, 13, 10, 26, 10]);
      int u32(int at) =>
          (bytes[at] << 24) |
          (bytes[at + 1] << 16) |
          (bytes[at + 2] << 8) |
          bytes[at + 3];
      return (width: u32(16), height: u32(20), colorType: bytes[25]);
    }

    final legacy = pngInfo('assets/icon/mabu.png');
    expect(legacy.width, 1024);
    expect(legacy.height, 1024);
    expect(legacy.colorType, 2, reason: 'opaque ink plate');

    final foreground = pngInfo('assets/icon/mabu_fg.png');
    expect(foreground.width, 1024);
    expect(foreground.height, 1024);
    expect(foreground.colorType, 6, reason: 'transparent adaptive layer');

    final mono = pngInfo('assets/icon/mabu_mono.png');
    expect(mono.width, 1024);
    expect(mono.height, 1024);
    expect(mono.colorType, 6, reason: 'transparent tintable mask');

    const densities = {
      'mdpi': 1,
      'hdpi': 1.5,
      'xhdpi': 2,
      'xxhdpi': 3,
      'xxxhdpi': 4,
    };
    for (final entry in densities.entries) {
      final d = entry.key;
      final scale = entry.value;
      final notif = pngInfo(
        'android/app/src/main/res/drawable-$d/ic_stat_mabu.png',
      );
      expect(notif.width, (24 * scale).round());
      expect(notif.height, (24 * scale).round());
      expect(notif.colorType, 6, reason: 'notification mask is RGBA at $d');

      final fg = pngInfo(
        'android/app/src/main/res/drawable-$d/ic_launcher_foreground.png',
      );
      expect(fg.width, (108 * scale).round());
      expect(fg.colorType, 6);

      final theme = pngInfo(
        'android/app/src/main/res/drawable-$d/ic_launcher_monochrome.png',
      );
      expect(theme.width, (108 * scale).round());
      expect(theme.colorType, 6);

      final launcher = pngInfo(
        'android/app/src/main/res/mipmap-$d/ic_launcher.png',
      );
      expect(launcher.width, (48 * scale).round());
    }

    final adaptive = File(
      'android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml',
    ).readAsStringSync();
    expect(adaptive, contains('<monochrome>'));
  });

  test('audio cues are tiny OGG Opus files in Android res/raw', () {
    const names = [
      'hold',
      'halfway',
      'ten_seconds',
      'target_reached',
      'new_record',
      'rest_over',
    ];
    var total = 0;
    for (final name in names) {
      final file = File('android/app/src/main/res/raw/$name.ogg');
      expect(file.existsSync(), isTrue, reason: name);
      final bytes = file.readAsBytesSync();
      expect(bytes.sublist(0, 4), [0x4F, 0x67, 0x67, 0x53]); // OggS
      expect(bytes.length, greaterThan(0));
      total += bytes.length;
    }
    expect(total, lessThan(8 * 1024));
  });

  test('R8 keeps the runtime-resolved notification icon', () {
    final keep = File('android/app/src/main/res/raw/keep.xml');
    expect(keep.existsSync(), isTrue);
    expect(keep.readAsStringSync(), contains('@drawable/ic_stat_mabu'));
  });

  testWidgets('the timer prompt asks for a font that has those glyphs', (
    tester,
  ) async {
    final repo = SessionRepository(AppDatabase());
    await tester.pumpWidget(
      MaterialApp(
        theme: MabuTheme.dark,
        home: TimerScreen(repo: repo, wakelock: FakeWakelock()),
      ),
    );
    await tester.pump();

    final prompt = find.text('Get into your $_mabu');
    final mark = tester.widget<Text>(prompt);
    final style = DefaultTextStyle.of(tester.element(prompt)).style
        .merge(mark.style);
    // A family chain that ends in MabuCJK keeps the numerals condensed and
    // still draws the hanzi in the prompt.
    expect(style.fontFamilyFallback, contains('MabuCJK'));

    // Dispose the timer screen so its periodic timer is cancelled.
    await tester.pumpWidget(const SizedBox());
  });
}

/// Codepoints mapped by the `cmap` table of a TrueType font.
Set<int> _cmapCodepoints(List<int> bytes) {
  int u16(int at) => (bytes[at] << 8) | bytes[at + 1];
  int u32(int at) =>
      (bytes[at] << 24) |
      (bytes[at + 1] << 16) |
      (bytes[at + 2] << 8) |
      bytes[at + 3];

  final numTables = u16(4);
  var cmapOffset = -1;
  for (var i = 0; i < numTables; i++) {
    final record = 12 + i * 16;
    final tag = String.fromCharCodes(bytes.sublist(record, record + 4));
    if (tag == 'cmap') cmapOffset = u32(record + 8);
  }
  if (cmapOffset < 0) return {};

  final result = <int>{};
  final subtableCount = u16(cmapOffset + 2);
  for (var i = 0; i < subtableCount; i++) {
    final record = cmapOffset + 4 + i * 8;
    final subtable = cmapOffset + u32(record + 4);
    final format = u16(subtable);
    if (format == 4) {
      final segX2 = u16(subtable + 6);
      final ends = subtable + 14;
      final starts = ends + segX2 + 2;
      for (var s = 0; s < segX2; s += 2) {
        final end = u16(ends + s);
        final start = u16(starts + s);
        if (end == 0xFFFF) continue;
        for (var c = start; c <= end; c++) {
          result.add(c);
        }
      }
    } else if (format == 12) {
      final groups = u32(subtable + 12);
      for (var g = 0; g < groups; g++) {
        final group = subtable + 16 + g * 12;
        for (var c = u32(group); c <= u32(group + 4); c++) {
          result.add(c);
        }
      }
    }
  }
  return result;
}

/// Kept for symmetry with the other suites' fake clock.
// ignore: unused_element
FakeClock _unusedClock() => FakeClock();
