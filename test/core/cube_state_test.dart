import 'package:cube_trainer/core/cube/cube.dart';
import 'package:flutter_test/flutter_test.dart';

CubeState run(String alg, [CubeState? from]) =>
    (from ?? CubeState.solved()).applyText(alg);

/// How many times [alg] must be repeated to bring a solved cube back.
int orderOf(String alg) {
  var c = CubeState.solved();
  final a = Algorithm.parse(alg);
  for (var n = 1; n <= 1260; n++) {
    c = c.apply(a);
    if (c == CubeState.solved()) return n;
  }
  return -1;
}

void main() {
  test('solved cube is solved and has the standard facelet string', () {
    final c = CubeState.solved();
    expect(c.isSolved, isTrue);
    expect(
      c.toFacelets(),
      'UUUUUUUUURRRRRRRRRFFFFFFFFFDDDDDDDDDLLLLLLLLLBBBBBBBBB',
    );
  });

  test('every single move changes the cube and 4 quarter turns undo it', () {
    for (final kind in MoveKind.values) {
      final once = run(kind.symbol);
      expect(once, isNot(CubeState.solved()), reason: kind.symbol);
      expect(
        run('${kind.symbol} ${kind.symbol} ${kind.symbol} ${kind.symbol}'),
        CubeState.solved(),
        reason: kind.symbol,
      );
      expect(run("${kind.symbol} ${kind.symbol}'"), CubeState.solved());
      expect(run('${kind.symbol}2'), run('${kind.symbol} ${kind.symbol}'));
    }
  });

  test('R matches the textbook facelet result', () {
    // Known result of a single R turn from solved (Kociemba facelet order).
    expect(
      run('R').toFacelets(),
      'UUFUUFUUF'
      'RRRRRRRRR'
      'FFDFFDFFD'
      'DDBDDBDDB'
      'LLLLLLLLL'
      'UBBUBBUBB',
    );
  });

  test('U matches the textbook facelet result', () {
    expect(
      run('U').toFacelets(),
      'UUUUUUUUU'
      'BBBRRRRRR'
      'RRRFFFFFF'
      'DDDDDDDDD'
      'FFFLLLLLL'
      'LLLBBBBBB',
    );
  });

  test('known move orders', () {
    expect(orderOf('R'), 4);
    expect(orderOf('R2'), 2);
    expect(orderOf("R U R' U'"), 6); // sexy move
    expect(orderOf('R U'), 105); // famous: (R U) has order 105
    expect(orderOf("R U R' U R U2 R'"), 6); // Sune
  });

  test('slice moves equal face turns plus rotations', () {
    // x = R M' L'   y = U E' D'   z = F S B'
    expect(run("R M' L'"), run('x'));
    expect(run("U E' D'"), run('y'));
    expect(run("F S B'"), run('z'));
    // Wide moves: r = R M',  l = L M,  u = U E',  d = D E,  f = F S,  b = B S'
    expect(run("R M'"), run('r'));
    expect(run('L M'), run('l'));
    expect(run("U E'"), run('u'));
    expect(run('D E'), run('d'));
    expect(run('F S'), run('f'));
    expect(run("B S'"), run('b'));
  });

  test('rotations move the centres the right way', () {
    // x follows R: the front centre goes to the top.
    expect(run('x')[Face.u.centre], Face.f.index);
    // y follows U: the front centre goes to the left.
    expect(run('y')[Face.l.centre], Face.f.index);
    // z follows F: the top centre goes to the right.
    expect(run('z')[Face.r.centre], Face.u.index);
    expect(run('x x x x'), CubeState.solved());
  });

  test('a rotated solved cube still counts as solved', () {
    expect(run("x y z2 M E' S").isSolved, isFalse); // slices scramble it
    expect(run('x y z2').isSolved, isTrue);
    expect(run('x y').normalized, CubeState.solved());
  });

  test('T-perm swaps exactly the right pieces', () {
    final c = run("R U R' U' R' F R2 U' R' U' R U R' F'");
    expect(c.f2lSolved, isTrue);
    expect(c.topOriented, isTrue);
    expect(c.isSolved, isFalse);
    // Swaps UL<->UR edges and UFR<->UBR corners; nothing else changes.
    // Corners keep their clockwise sticker order (U,R,F at UFR; U,B,R at
    // UBR), so the swapped corners show these colours:
    final expected = CubeState.solved().toFacelets().split('');
    expected[Face.r.offset + 1] = 'L'; // UR edge now holds the UL piece
    expected[Face.l.offset + 1] = 'R';
    expected[Face.r.offset + 0] =
        'B'; // UFR slot: U stays U, R piece-sticker...
    expected[Face.f.offset + 2] = 'R'; // ...goes to B side, F to R side
    expected[Face.r.offset + 2] = 'F'; // UBR slot, same idea
    expected[Face.b.offset + 0] = 'R';
    expect(c.toFacelets(), expected.join());
    // A T-perm is its own inverse.
    expect(run("R U R' U' R' F R2 U' R' U' R U R' F'", c), CubeState.solved());
  });

  test('sune orients 3 corners but keeps F2L', () {
    final c = run("R U R' U R U2 R'");
    expect(c.f2lSolved, isTrue);
    expect(c.topOriented, isFalse);
  });

  test('predicates: AUF, cross and F2L on partial states', () {
    expect(run('U').isSolved, isFalse);
    expect(run('U').isSolvedUpToAuf, isTrue);
    expect(run("U'").f2lSolved, isTrue);
    expect(run('R').crossSolved, isFalse);
    expect(run('U2').crossSolved, isTrue);
    expect(run('R U R').f2lSolved, isFalse);
  });

  test('inverse then alg restores a scrambled cube', () {
    final scramble = Algorithm.parse("F R' U2 B L D' R2 U F2 L' B2 D");
    final alg = Algorithm.parse("r U R' U' M' U R U' R' f2");
    final start = CubeState.solved().apply(scramble);
    expect(start.apply(alg).apply(alg.inverse), start);
  });

  test('facelet string round trip and validation', () {
    final c = run("R U F' L2 D B'");
    expect(CubeState.fromFacelets(c.toFacelets()), c);
    expect(() => CubeState.fromFacelets('UUU'), throwsFormatException);
    expect(() => CubeState.fromFacelets('X' * 54), throwsFormatException);
  });

  test('stickers keep their count: every colour appears exactly 9 times', () {
    final c = run("R U2 F' L D2 B R' U' M E S x");
    final counts = List.filled(6, 0);
    for (var i = 0; i < 54; i++) {
      counts[c[i]]++;
    }
    expect(counts, everyElement(9));
  });

  group('CubeState.solvedBy: the cube an alg solves, centres home', () {
    CubeState solvedBy(String alg) => CubeState.solvedBy(Algorithm.parse(alg));

    test('running the alg on it gives a solved cube, centres start home', () {
      for (final alg in [
        "R U R' U'",
        "y L' U' L",
        "x R' U R' D2 R U' R' D2 R2",
      ]) {
        final c = solvedBy(alg);
        for (final f in Face.values) {
          expect(c[f.centre], f.index, reason: alg);
        }
        expect(c.applyText(alg).isSolved, isTrue, reason: alg);
      }
    });

    test('a starting rotation does not move the problem to another place', () {
      // y then left-hand moves works on the slot that was front-right.
      expect(solvedBy("y L' U' L").unsolvedSlots, {'FR'});
      expect(solvedBy("R U R'").unsolvedSlots, {'FR'});
      // This A-perm starts with x: the case must still be in the top layer.
      final a = solvedBy("x R' U R' D2 R U' R' D2 R2");
      expect(a.f2lSolved, isTrue);
      expect(a.topOriented, isTrue);
    });
  });

  test('unsolvedSlots names the F2L slots that are not solved', () {
    expect(CubeState.solved().unsolvedSlots, isEmpty);
    expect(run('U2').unsolvedSlots, isEmpty);
    expect(run("R U R'").unsolvedSlots, {'FR'});
    expect(run("L' U L").unsolvedSlots, {'FL'});
    expect(run("R' U R").unsolvedSlots, {'BR'});
    expect(run("L U L'").unsolvedSlots, {'BL'});
    expect(run('F').unsolvedSlots, {'FR', 'FL'});
    expect(run("y R U R'").unsolvedSlots, {'BR'}); // seen with centres home
  });
}
