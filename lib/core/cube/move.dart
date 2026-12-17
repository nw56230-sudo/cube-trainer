import 'geometry.dart';

/// Every turn kind in standard notation.
///
/// [axis] is the direction of a clockwise quarter turn of that move.
/// A layer is turned when its depth (`axis . position`) is within
/// [minDepth]..[maxDepth]. Slice moves follow the standard convention:
/// M follows L, E follows D, S follows F.
enum MoveKind {
  // Outer faces.
  u('U', (0, 1, 0), 1, 1),
  d('D', (0, -1, 0), 1, 1),
  r('R', (1, 0, 0), 1, 1),
  l('L', (-1, 0, 0), 1, 1),
  f('F', (0, 0, 1), 1, 1),
  b('B', (0, 0, -1), 1, 1),
  // Wide turns (face plus the middle slice): r, u, f ... same as Rw, Uw, Fw.
  wideU('u', (0, 1, 0), 0, 1),
  wideD('d', (0, -1, 0), 0, 1),
  wideR('r', (1, 0, 0), 0, 1),
  wideL('l', (-1, 0, 0), 0, 1),
  wideF('f', (0, 0, 1), 0, 1),
  wideB('b', (0, 0, -1), 0, 1),
  // Middle slices.
  sliceM('M', (-1, 0, 0), 0, 0),
  sliceE('E', (0, -1, 0), 0, 0),
  sliceS('S', (0, 0, 1), 0, 0),
  // Whole-cube rotations.
  rotX('x', (1, 0, 0), -1, 1),
  rotY('y', (0, 1, 0), -1, 1),
  rotZ('z', (0, 0, 1), -1, 1);

  const MoveKind(this.symbol, this.axis, this.minDepth, this.maxDepth);

  final String symbol;
  final Vec axis;
  final int minDepth;
  final int maxDepth;

  bool get isRotation => index >= MoveKind.rotX.index;

  /// For each sticker index, the index it moves to in one clockwise quarter
  /// turn of this kind.
  List<int> get quarterTurn => _quarterTurns[index];
}

final List<List<int>> _quarterTurns = List.unmodifiable([
  for (final kind in MoveKind.values) _buildQuarterTurn(kind),
]);

List<int> _buildQuarterTurn(MoveKind kind) {
  final dest = List<int>.generate(54, (i) => i);
  for (final s in stickerSpots) {
    final depth = dot(kind.axis, s.position);
    if (depth < kind.minDepth || depth > kind.maxDepth) continue;
    final p = rotateClockwise(kind.axis, s.position);
    final n = rotateClockwise(kind.axis, s.normal);
    dest[s.index] = stickerIndexAt(p, n);
  }
  return List.unmodifiable(dest);
}

/// A move: a [kind] turned [turns] quarter turns clockwise (1, 2 or 3).
class Move {
  const Move(this.kind, [this.turns = 1]) : assert(turns >= 1 && turns <= 3);

  final MoveKind kind;
  final int turns;

  Move get inverse => Move(kind, 4 - turns);

  @override
  String toString() => '${kind.symbol}${const ['', '', '2', "'"][turns]}';

  @override
  bool operator ==(Object other) =>
      other is Move && other.kind == kind && other.turns == turns;

  @override
  int get hashCode => Object.hash(kind, turns);
}
