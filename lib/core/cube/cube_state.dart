import 'dart:typed_data';

import 'algorithm.dart';
import 'geometry.dart';
import 'move.dart';

/// An immutable 3x3 cube: 54 stickers, each holding the [Face] index of its
/// colour. Layout is the usual Kociemba order U, R, F, D, L, B with 9
/// stickers per face, row by row as seen from outside the cube.
class CubeState {
  /// A solved cube.
  CubeState.solved()
    : _s = Uint8List.fromList([for (var i = 0; i < 54; i++) i ~/ 9]);

  CubeState._(this._s);

  /// Builds a cube from 54 letters of `URFDLB` (see [Face.letter]).
  factory CubeState.fromFacelets(String facelets) {
    if (facelets.length != 54) {
      throw FormatException('Need 54 facelets, got ${facelets.length}');
    }
    final s = Uint8List(54);
    for (var i = 0; i < 54; i++) {
      final f = Face.values.indexWhere((f) => f.letter == facelets[i]);
      if (f < 0) {
        throw FormatException("Bad facelet '${facelets[i]}'", facelets, i);
      }
      s[i] = f;
    }
    return CubeState._(s);
  }

  /// The cube that [alg] solves, held so that every centre is home.
  ///
  /// An alg that starts with a rotation (`y ...`, `x ...`) still gives the
  /// case exactly where a solver would see it before picking up the cube.
  factory CubeState.solvedBy(Algorithm alg) =>
      CubeState.solved().apply(alg.inverse).recoloured;

  final Uint8List _s;

  /// Colour (as a [Face] index) of sticker [i].
  int operator [](int i) => _s[i];

  /// Colour of sticker ([row], [col]) of [face].
  int sticker(Face face, int row, int col) => _s[face.offset + row * 3 + col];

  String toFacelets() =>
      String.fromCharCodes(_s.map((c) => Face.values[c].letter.codeUnitAt(0)));

  CubeState applyMove(Move move) {
    final dest = move.kind.quarterTurn;
    var cur = _s;
    for (var t = 0; t < move.turns; t++) {
      final next = Uint8List(54);
      for (var i = 0; i < 54; i++) {
        next[dest[i]] = cur[i];
      }
      cur = next;
    }
    return CubeState._(cur);
  }

  CubeState apply(Algorithm alg) {
    var c = this;
    for (final m in alg.moves) {
      c = c.applyMove(m);
    }
    return c;
  }

  /// Applies notation text, e.g. `cube.applyText("R U R' U'")`.
  CubeState applyText(String notation) => apply(Algorithm.parse(notation));

  // ---------------------------------------------------------------------
  // Orientation: slice moves and x/y/z turn the centres, so a cube can be
  // "solved" but rotated. These helpers compare after undoing the rotation.
  // ---------------------------------------------------------------------

  bool get _centresHome => Face.values.every((f) => _s[f.centre] == f.index);

  /// This cube turned as a whole so that every centre is back where it
  /// started (U centre on top, F centre in front, ...).
  CubeState get normalized {
    if (_centresHome) return this;
    for (final rot in _rotations) {
      final c = apply(rot);
      if (c._centresHome) return c;
    }
    throw StateError('Centres are not a valid rotation: ${toFacelets()}');
  }

  /// This cube, not turned, but with its colours renamed so that every centre
  /// is home: the same case, held from this side.
  CubeState get recoloured {
    final home = Uint8List(6);
    for (final f in Face.values) {
      home[_s[f.centre]] = f.index;
    }
    return CubeState._(Uint8List.fromList([for (final s in _s) home[s]]));
  }

  /// True if every face is one colour, ignoring whole-cube rotation.
  bool get isSolved {
    final n = normalized;
    for (var i = 0; i < 54; i++) {
      if (n._s[i] != i ~/ 9) return false;
    }
    return true;
  }

  /// Solved except the top layer may need a U turn (AUF).
  bool get isSolvedUpToAuf => _anyAuf((c) => c.isSolved);

  /// The first two layers and the cross are solved (D face, and the lower
  /// two rows of every side face).
  bool get f2lSolved {
    final n = normalized;
    for (var i = 0; i < 9; i++) {
      if (n._s[Face.d.offset + i] != Face.d.index) return false;
    }
    for (final f in [Face.r, Face.f, Face.l, Face.b]) {
      for (var i = 3; i < 9; i++) {
        if (n._s[f.offset + i] != f.index) return false;
      }
    }
    return true;
  }

  /// The F2L slots (`FR`, `FL`, `BL`, `BR`) whose corner or edge is wrong.
  Set<String> get unsolvedSlots {
    final n = normalized;
    return {
      for (final s in stickerSpots)
        if (s.position.$1 != 0 &&
            s.position.$2 < 1 &&
            s.position.$3 != 0 &&
            n._s[s.index] != s.face.index)
          '${s.position.$3 > 0 ? 'F' : 'B'}${s.position.$1 > 0 ? 'R' : 'L'}',
    };
  }

  /// The D cross: four D edges placed and matching their centres.
  bool get crossSolved {
    final n = normalized;
    for (final i in [1, 3, 5, 7]) {
      if (n._s[Face.d.offset + i] != Face.d.index) return false;
    }
    for (final f in [Face.r, Face.f, Face.l, Face.b]) {
      if (n._s[f.offset + 7] != f.index) return false;
    }
    return true;
  }

  /// The whole top face is the U colour (OLL is done).
  bool get topOriented {
    final n = normalized;
    for (var i = 0; i < 9; i++) {
      if (n._s[Face.u.offset + i] != Face.u.index) return false;
    }
    return true;
  }

  /// The four top edges show the U colour (the top cross).
  bool get topEdgesOriented {
    final n = normalized;
    return [1, 3, 5, 7].every((i) => n._s[Face.u.offset + i] == Face.u.index);
  }

  /// The four top corners fit each other, whatever the edges do.
  bool get topCornersSolvedUpToAuf => _anyAuf(
    (c) => stickerSpots.every(
      (s) => !s.isCorner || s.position.$2 != 1 || c._s[s.index] == s.face.index,
    ),
  );

  /// F2L solved and the last layer solved up to an AUF (PLL is done).
  bool get f2lAndLastLayerSolvedUpToAuf => f2lSolved && isSolvedUpToAuf;

  bool _anyAuf(bool Function(CubeState) test) {
    var c = normalized;
    for (var t = 0; t < 4; t++) {
      if (test(c)) return true;
      c = c.applyMove(const Move(MoveKind.u));
    }
    return false;
  }

  @override
  bool operator ==(Object other) {
    if (other is! CubeState) return false;
    for (var i = 0; i < 54; i++) {
      if (_s[i] != other._s[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll(_s);

  @override
  String toString() => toFacelets();
}

/// The 24 whole-cube rotations, as short x/y algorithms found by search.
final List<Algorithm> _rotations = _buildRotations();

List<Algorithm> _buildRotations() {
  const gens = [Move(MoveKind.rotX), Move(MoveKind.rotY)];
  final seen = <String, Algorithm>{
    CubeState.solved().toFacelets(): Algorithm.empty,
  };
  var frontier = <Algorithm>[Algorithm.empty];
  while (frontier.isNotEmpty) {
    final next = <Algorithm>[];
    for (final alg in frontier) {
      for (final g in gens) {
        final cand = Algorithm([...alg.moves, g]);
        final key = CubeState.solved().apply(cand).toFacelets();
        if (seen.containsKey(key)) continue;
        seen[key] = cand;
        next.add(cand);
      }
    }
    frontier = next;
  }
  return List.unmodifiable(seen.values);
}
