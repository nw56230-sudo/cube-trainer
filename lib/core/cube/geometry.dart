/// 3D geometry of the 54 stickers of a 3x3 cube.
///
/// Coordinates: x points right (R), y points up (U), z points toward the
/// viewer (F). Every sticker has an integer position (each axis -1, 0 or 1)
/// and a unit normal. All moves are computed by rotating these vectors, so no
/// permutation table is typed in by hand.
library;

/// An integer 3D vector.
typedef Vec = (int x, int y, int z);

/// The six faces, in Kociemba order. The order is also the sticker colour id.
enum Face {
  u('U', (0, 1, 0)),
  r('R', (1, 0, 0)),
  f('F', (0, 0, 1)),
  d('D', (0, -1, 0)),
  l('L', (-1, 0, 0)),
  b('B', (0, 0, -1));

  const Face(this.letter, this.normal);

  final String letter;
  final Vec normal;

  /// Index of the first sticker of this face in the 54-sticker array.
  int get offset => index * 9;

  /// Index of this face's centre sticker.
  int get centre => offset + 4;
}

/// Position of sticker ([row], [col]) of [face], each 0..2, as seen when
/// looking at the face from outside (U: back is up; D: front is up).
Vec facePosition(Face face, int row, int col) {
  switch (face) {
    case Face.u:
      return (col - 1, 1, row - 1);
    case Face.r:
      return (1, 1 - row, 1 - col);
    case Face.f:
      return (col - 1, 1 - row, 1);
    case Face.d:
      return (col - 1, -1, 1 - row);
    case Face.l:
      return (-1, 1 - row, col - 1);
    case Face.b:
      return (1 - col, 1 - row, -1);
  }
}

int dot(Vec a, Vec b) => a.$1 * b.$1 + a.$2 * b.$2 + a.$3 * b.$3;

Vec cross(Vec a, Vec b) => (
  a.$2 * b.$3 - a.$3 * b.$2,
  a.$3 * b.$1 - a.$1 * b.$3,
  a.$1 * b.$2 - a.$2 * b.$1,
);

Vec scale(Vec a, int k) => (a.$1 * k, a.$2 * k, a.$3 * k);

Vec sub(Vec a, Vec b) => (a.$1 - b.$1, a.$2 - b.$2, a.$3 - b.$3);

/// Rotates [v] a quarter turn clockwise as seen from the tip of [axis]
/// (looking back toward the origin). [axis] must be a unit axis vector.
///
/// This is Rodrigues' rotation formula at -90 degrees:
/// `a(a.v) - a x v`.
Vec rotateClockwise(Vec axis, Vec v) =>
    sub(scale(axis, dot(axis, v)), cross(axis, v));

/// One sticker slot on the cube.
class StickerSpot {
  const StickerSpot(this.index, this.face, this.row, this.col, this.position);

  /// 0..53: `face.index * 9 + row * 3 + col`.
  final int index;
  final Face face;
  final int row;
  final int col;
  final Vec position;

  Vec get normal => face.normal;

  /// How many stickers its piece has: 1 for a centre, 2 for an edge, 3 for a
  /// corner.
  int get _pieceSize =>
      position.$1.abs() + position.$2.abs() + position.$3.abs();

  bool get isCentre => _pieceSize == 1;
  bool get isEdge => _pieceSize == 2;
  bool get isCorner => _pieceSize == 3;
}

/// All 54 sticker slots, indexed by sticker index.
final List<StickerSpot> stickerSpots = List.unmodifiable([
  for (final face in Face.values)
    for (var row = 0; row < 3; row++)
      for (var col = 0; col < 3; col++)
        StickerSpot(
          face.offset + row * 3 + col,
          face,
          row,
          col,
          facePosition(face, row, col),
        ),
]);

int _key(Vec p, Vec n) {
  final pos = ((p.$1 + 1) * 3 + (p.$2 + 1)) * 3 + (p.$3 + 1);
  final face = Face.values.indexWhere((f) => f.normal == n);
  return pos * 6 + face;
}

final Map<int, int> _indexByKey = {
  for (final s in stickerSpots) _key(s.position, s.normal): s.index,
};

/// Index of the sticker at position [p] facing [n].
int stickerIndexAt(Vec p, Vec n) => _indexByKey[_key(p, n)]!;
