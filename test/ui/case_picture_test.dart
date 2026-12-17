import 'dart:ui';

import 'package:cube_trainer/core/cube/cube.dart';
import 'package:cube_trainer/ui/case_picture.dart';
import 'package:flutter_test/flutter_test.dart';

/// Colours of one row of the picture, left to right, as face letters.
/// Row 0 is the back side, 1 to 3 the top, 4 the front side.
List<String> rows(List<(Rect, Face?)> stickers) {
  final centres = [
    for (final (r, f) in stickers) (r.center.dy, r.center.dx, f?.letter ?? '-'),
  ]..sort((a, b) => a.$1 == b.$1 ? a.$2.compareTo(b.$2) : a.$1.compareTo(b.$1));
  final result = <String>[];
  double? y;
  for (final (dy, _, letter) in centres) {
    if (y == null || dy - y > .05) {
      result.add('');
      y = dy;
    }
    result.last += letter;
  }
  return result;
}

void main() {
  test('a solved cube: back at the top, left and right at the sides', () {
    expect(rows(topView(CubeState.solved())), [
      'BBB',
      'LUUUR',
      'LUUUR',
      'LUUUR',
      'FFF',
    ]);
  });

  test('it shows the cube it is given, not just a solved one', () {
    // U turns the front row to the left side.
    expect(rows(topView(CubeState.solved().applyText('U'))), [
      'LLL',
      'FUUUB',
      'FUUUB',
      'FUUUB',
      'RRR',
    ]);
  });

  test('OLL pictures only colour the top colour', () {
    final sune = CubeState.solvedBy(Algorithm.parse("R U R' U R U2 R'"));
    final all = rows(topView(sune)), top = rows(topView(sune, onlyTop: true));
    expect(top.join().replaceAll(RegExp('[U-]'), ''), isEmpty);
    expect('U'.allMatches(top.join()), hasLength(9));
    for (var i = 0; i < 5; i++) {
      expect(top[i], all[i].replaceAll(RegExp('[^U]'), '-'));
    }
  });

  test('every sticker is inside the picture and none overlap', () {
    final stickers = topView(CubeState.solved());
    expect(stickers, hasLength(21));
    for (final (i, (a, _)) in stickers.indexed) {
      expect(
        const Rect.fromLTRB(0, 0, 1, 1).expandToInclude(a),
        const Rect.fromLTRB(0, 0, 1, 1),
      );
      for (final (b, _) in stickers.skip(i + 1)) {
        expect(a.overlaps(b), isFalse);
      }
    }
  });
}
