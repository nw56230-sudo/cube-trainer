import 'package:cube_trainer/core/cube/cube.dart';
import 'package:flutter_test/flutter_test.dart';

CubeState solvedBy(String alg) => CubeState.solvedBy(Algorithm.parse(alg));

const tPerm = "R U R' U' R' F R2 U' R' U' R U R' F'";
const sune = "R U R' U R U2 R'";

void main() {
  group('pllCube: arrows say where each piece has to go', () {
    test('swaps', () {
      expect(pllCube('UFR<>UBR UL<>UR'), solvedBy(tPerm));
    });

    test('cycles run in the direction of the arrows', () {
      const ua = "M2 U M U2 M' U M2", ub = "M2 U' M U2 M' U' M2";
      expect(pllCube('UR>UL>UF'), solvedBy(ua));
      expect(pllCube('UL>UR>UF'), solvedBy(ub));
      expect(solvedBy(ua), isNot(solvedBy(ub)));
    });

    test('rejects arrows between a corner and an edge, or unknown places', () {
      expect(() => pllCube('UFR<>UL'), throwsFormatException);
      expect(() => pllCube('UFR<>UXR'), throwsFormatException);
      expect(() => pllCube('UFR<>DFR'), throwsFormatException);
      expect(() => pllCube('UFR'), throwsFormatException);
    });

    test('rejects a place used twice', () {
      expect(() => pllCube('UFR<>UBR UFR<>UFL'), throwsFormatException);
    });
  });

  group('ollCube: a picture of the top-colour stickers', () {
    const sunePicture = [
      '.Y...', // back side
      '..Y.Y', // left side, top face, right side
      '.YYY.',
      '.YY..',
      '...Y.', // front side
    ];

    test('makes a cube with that pattern and F2L solved', () {
      final c = ollCube(sunePicture);
      expect(c.f2lSolved, isTrue);
      expect(c.topOriented, isFalse);
      expect(c.sticker(Face.b, 0, 2), Face.u.index);
      expect(c.sticker(Face.r, 0, 2), Face.u.index);
      expect(c.sticker(Face.f, 0, 2), Face.u.index);
      expect(c.sticker(Face.u, 2, 0), Face.u.index);
      expect(c.applyText(sune).topOriented, isTrue);
      expect(c.applyText(sune).f2lSolved, isTrue);
    });

    test('rejects pictures no cube can show', () {
      final twoOnOneCorner = [...sunePicture]..[0] = '.Y.Y.';
      final edgeMissing = [...sunePicture]..[1] = '....Y';
      expect(() => ollCube(twoOnOneCorner), throwsFormatException);
      expect(() => ollCube(edgeMissing), throwsFormatException);
      expect(() => ollCube(['.Y...']), throwsFormatException);
    });

    test('rejects one twisted corner or one flipped edge on its own', () {
      const oneCorner = ['.Y...', '..YY.', '.YYY.', '.YYY.', '.....'];
      const oneEdge = ['..Y..', '.Y.Y.', '.YYY.', '.YYY.', '.....'];
      expect(() => ollCube(oneCorner), throwsFormatException);
      expect(() => ollCube(oneEdge), throwsFormatException);
    });
  });

  group('f2lCube: where the front-right corner and edge are', () {
    test('both on top', () {
      final c = f2lCube(
        corner: 'UFR',
        whiteFaces: 'R',
        edge: 'UB',
        frontFaces: 'U',
      );
      expect(c.crossSolved, isTrue);
      expect(c.unsolvedSlots, {'FR'});
      expect(c.applyText("R U R'").f2lSolved, isTrue);
      expect(c.applyText("R U' R'").f2lSolved, isFalse);
    });

    test('both in the slot but wrong', () {
      final flippedEdge = f2lCube(
        corner: 'DFR',
        whiteFaces: 'D',
        edge: 'FR',
        frontFaces: 'R',
      );
      expect(flippedEdge.crossSolved, isTrue);
      expect(flippedEdge.unsolvedSlots, {'FR'});
      expect(flippedEdge.sticker(Face.f, 1, 2), Face.r.index);
      expect(flippedEdge.sticker(Face.r, 1, 0), Face.f.index);
      expect(flippedEdge.sticker(Face.f, 2, 2), Face.f.index);
    });

    test('rejects impossible descriptions', () {
      CubeState cube(String c, String w, String e, String f) =>
          f2lCube(corner: c, whiteFaces: w, edge: e, frontFaces: f);
      expect(() => cube('UFR', 'L', 'UB', 'U'), throwsFormatException);
      expect(() => cube('UFR', 'R', 'UB', 'F'), throwsFormatException);
      expect(() => cube('UF', 'U', 'UB', 'U'), throwsFormatException);
      expect(() => cube('DFL', 'D', 'UB', 'U'), throwsFormatException);
      expect(() => cube('UFR', 'U', 'FL', 'F'), throwsFormatException);
    });
  });

  group('caseKey: equal for the same case, different otherwise', () {
    String key(AlgSet set, String alg) => caseKey(set, solvedBy(alg));

    test('ignores U turns before the alg', () {
      for (final u in ['U', 'U2', "U'"]) {
        expect(key(AlgSet.pll, '$u $tPerm'), key(AlgSet.pll, tPerm));
        expect(key(AlgSet.oll, '$u $sune'), key(AlgSet.oll, sune));
        expect(key(AlgSet.f2l, "$u R U R'"), key(AlgSet.f2l, "R U R'"));
      }
    });

    test('PLL also ignores a last U turn', () {
      expect(key(AlgSet.pll, '$tPerm U'), key(AlgSet.pll, tPerm));
      expect(key(AlgSet.pll, "U2 $tPerm U'"), key(AlgSet.pll, tPerm));
    });

    test('OLL ignores how the pieces are permuted', () {
      // Same orientation, then a T-perm: still the same OLL case.
      expect(key(AlgSet.oll, '$sune $tPerm'), key(AlgSet.oll, sune));
    });

    test('tells mirror and inverse cases apart', () {
      const antisune = "R U2 R' U' R U' R'";
      expect(key(AlgSet.oll, antisune), isNot(key(AlgSet.oll, sune)));
      expect(
        key(AlgSet.pll, "M2 U M U2 M' U M2"),
        isNot(key(AlgSet.pll, "M2 U' M U2 M' U' M2")),
      );
      expect(key(AlgSet.f2l, "R U R'"), isNot(key(AlgSet.f2l, "R U' R'")));
      expect(key(AlgSet.f2l, "R U R'"), isNot(key(AlgSet.f2l, "y L' U' L")));
    });
  });

  test('isDone: what counts as finished for each set', () {
    final solved = CubeState.solved();
    for (final set in AlgSet.values) {
      expect(isDone(set, solved), isTrue);
      expect(isDone(set, solved.applyText('U')), isTrue, reason: 'AUF is fine');
      expect(isDone(set, solved.applyText('R')), isFalse);
      expect(isDone(set, solved.applyText('D')), isFalse, reason: '$set');
    }
    final permuted = solved.applyText(tPerm);
    expect(isDone(AlgSet.pll, permuted), isFalse);
    expect(isDone(AlgSet.oll, permuted), isTrue);
    final twisted = solved.applyText(sune);
    expect(isDone(AlgSet.oll, twisted), isFalse);
    expect(isDone(AlgSet.f2l, twisted), isTrue);
  });
}
