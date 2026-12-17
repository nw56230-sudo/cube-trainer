import 'dart:io';
import 'dart:ui';

import 'package:cube_trainer/core/cube/cube.dart';
import 'package:cube_trainer/data/alg_library.dart';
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

final library = AlgLibrary.parse(File('assets/algs.json').readAsStringSync());

void main() {
  test('a solved cube: back at the top, left and right at the sides', () {
    expect(rows(topView(AlgSet.pll, CubeState.solved())), [
      'BBB',
      'LUUUR',
      'LUUUR',
      'LUUUR',
      'FFF',
    ]);
  });

  test('it shows the cube it is given, not just a solved one', () {
    // U turns the front row to the left side.
    expect(rows(topView(AlgSet.pll, CubeState.solved().applyText('U'))), [
      'LLL',
      'FUUUB',
      'FUUUB',
      'FUUUB',
      'RRR',
    ]);
  });

  test('OLL pictures only colour the top colour', () {
    final sune = CubeState.solvedBy(Algorithm.parse("R U R' U R U2 R'"));
    final all = rows(topView(AlgSet.pll, sune)),
        top = rows(topView(AlgSet.oll, sune));
    expect(top.join().replaceAll(RegExp('[U-]'), ''), isEmpty);
    expect('U'.allMatches(top.join()), hasLength(9));
    for (var i = 0; i < 5; i++) {
      expect(top[i], all[i].replaceAll(RegExp('[^U]'), '-'));
    }
  });

  test('every sticker is inside the picture and none overlap', () {
    final stickers = topView(AlgSet.pll, CubeState.solved());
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

  group('what is greyed out', () {
    CubeState solvedBy(String alg) => CubeState.solvedBy(Algorithm.parse(alg));
    List<Face?> colours(AlgSet set, String alg) => [
      for (final (_, face) in topView(set, solvedBy(alg))) face,
    ];

    test('the first look of 2-look OLL shows yellow edges only', () {
      final shown = colours(AlgSet.ollEdges, "F R U R' U' F'");
      // The centre, the two edges of the line, and two on the sides.
      expect(shown.nonNulls, hasLength(5));
      expect(shown.nonNulls, everyElement(Face.u));
    });

    test('the first look of 2-look PLL hides the sides of the edges', () {
      final shown = colours(
        AlgSet.pllCorners,
        "R U R' U' R' F R2 U' R' U' R U R' F'",
      );
      expect(shown.where((f) => f == null), hasLength(4));
      expect(shown.where((f) => f == Face.u), hasLength(9));
    });
  });

  group('cornerView: F2L seen from the front right', () {
    final easy = CubeState.solvedBy(Algorithm.parse("R U R'"));

    test('draws the 27 stickers of three sides inside the picture', () {
      final view = cornerView(easy);
      expect(view, hasLength(27));
      for (final (corners, _) in view) {
        expect(corners, hasLength(4));
        for (final c in corners) {
          expect(c.dx, inInclusiveRange(0, 1));
          expect(c.dy, inInclusiveRange(0, 1));
        }
      }
    });

    test('top is above, front on the left, right on the right', () {
      Offset middle(Face face) {
        final (corners, _) =
            cornerView(CubeState.solved())[switch (face) {
              Face.u => 4,
              Face.r => 13,
              _ => 22,
            }];
        return corners.reduce((a, b) => a + b) / 4;
      }

      expect(middle(Face.u).dy, lessThan(middle(Face.f).dy));
      expect(middle(Face.f).dx, lessThan(middle(Face.r).dx));
    });

    test('shows the pair and the solved part, greys out the rest', () {
      final faces = [for (final (_, face) in cornerView(easy)) face];
      // On top: the yellow centre, one corner and one edge sticker.
      expect(faces.take(9).nonNulls, hasLength(3));
      // On the sides: grey for the rest of the top row and for the empty slot.
      expect(faces.skip(9).where((f) => f == null), hasLength(4 + 4));
      expect(faces.where((f) => f == Face.d), hasLength(1));
    });

    test('every F2L case shows both pieces of its pair', () {
      for (final c in library.cases.where((c) => c.set == AlgSet.f2l)) {
        for (final a in c.algs) {
          final view = cornerView(CubeState.solvedBy(a.moves));
          final white = view.where((s) => s.$2 == Face.d).length;
          // White is only hidden when the corner is in its slot, white down.
          final hidden =
              c.name.startsWith('Corner in slot 5') ||
              c.name.startsWith('Corner in slot 6') ||
              c.name == 'Both in slot 5';
          expect(white, hidden ? 0 : 1, reason: '${c.name}: ${a.text}');
        }
      }
    });
  });
}
