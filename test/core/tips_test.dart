import 'dart:io';

import 'package:cube_trainer/core/cube/cube.dart';
import 'package:cube_trainer/data/alg_library.dart';
import 'package:flutter_test/flutter_test.dart';

final library = AlgLibrary.parse(File('assets/algs.json').readAsStringSync());

Iterable<AlgCase> casesOf(AlgSet set) =>
    library.cases.where((c) => c.set == set);

CubeState solvedBy(String alg) => CubeState.solvedBy(Algorithm.parse(alg));

void main() {
  test('every case has a tip for the picture of each of its algs', () {
    for (final c in library.cases) {
      for (final a in c.algs) {
        final tip = caseTip(c.set, CubeState.solvedBy(a.moves));
        expect(tip, endsWith('.'), reason: '${c.name}: ${a.text}');
        expect(tip.length, lessThan(130), reason: tip);
      }
    }
  });

  test('a tip never fits two different cases, from whatever angle', () {
    final owner = <(String, String), String>{};
    for (final c in library.cases) {
      // The OLL page shows the shape next to the tip, so that is known too.
      final shape = c.set == AlgSet.oll ? c.group : c.set.name;
      var cube = c.pattern;
      for (var turn = 0; turn < 4; turn++) {
        if (c.set != AlgSet.f2l || turn == 0) {
          final other = owner.putIfAbsent((
            shape,
            caseTip(c.set, cube),
          ), () => c.name);
          expect(other, c.name, reason: caseTip(c.set, cube));
        }
        // Looking at the same case from the next side.
        cube = cube.applyText("y").recoloured;
      }
    }
  });

  group('tips say what is in the picture', () {
    void check(AlgSet set, String alg, String tip) =>
        expect(caseTip(set, solvedBy(alg)), tip, reason: alg);

    test('PLL', () {
      // Checked by eye against the pictures on J Perm's PLL page.
      check(
        AlgSet.pll,
        "R U R' U' R' F R2 U' R' U' (R U R') F'",
        'Headlights on the left, with a block of two next to them in front '
            'and at the back.',
      );
      check(
        AlgSet.pll,
        "M2 U M U2 M' U M2",
        'Bar at the back, headlights on the other sides. The front middle '
            'matches the headlights on the right.',
      );
      check(
        AlgSet.pll,
        "M2 U M2 U2 M2 U M2",
        'Headlights on every side, with the opposite colour between them.',
      );
      check(
        AlgSet.pll,
        "x' L' U L D' L' U' L D L' U' L D' L' U L D",
        'Every side shows three different colours.',
      );
    });

    test('OLL', () {
      check(AlgSet.oll, "F R U R' U' F'", 'Yellow headlights on the left.');
      check(
        AlgSet.oll,
        "R U R' U' R' F R F'",
        'Yellow blocks of two in front and at the back.',
      );
    });

    test('F2L', () {
      check(
        AlgSet.f2l,
        "R U R'",
        'Corner above its slot, white on the right. Edge at the back, and the '
            'two top colours differ.',
      );
      check(
        AlgSet.f2l,
        "(U R U' R')3",
        'Corner above its slot, white up. Edge in its slot, the right way '
            'round.',
      );
    });

    test('2-look', () {
      check(
        AlgSet.ollEdges,
        "F R U R' U' F'",
        'Two yellow edges opposite each other make a line. Ignore the corners.',
      );
      check(
        AlgSet.pllCorners,
        "R U R' U' R' F R2 U' R' U' R U R' F'",
        'Headlights on the left only. Ignore the edges.',
      );
    });
  });
}
