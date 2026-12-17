/// What a PLL, OLL or F2L case looks like, independent of any algorithm.
///
/// Each builder turns a short, human-readable description into a real cube,
/// so an algorithm can be judged by running it, not by comparing text.
library;

import 'cube_state.dart';
import 'geometry.dart';
import 'move.dart';

enum AlgSet {
  pll('PLL'),
  oll('OLL'),
  f2l('F2L'),

  /// The first look of 2-look OLL: only the top edges matter.
  ollEdges('2-look OLL'),

  /// The first look of 2-look PLL: only the top corners matter.
  pllCorners('2-look PLL');

  const AlgSet(this.label);

  final String label;
}

const _topCorners = ['UBL', 'UBR', 'UFR', 'UFL'];
const _topEdges = ['UB', 'UR', 'UF', 'UL'];

/// A cube whose last layer is permuted as [arrows] show.
///
/// `UFR<>UBR UL<>UR` swaps two corners and two edges. `UR>UL>UF` is a cycle:
/// the piece at UR belongs at UL, the one at UL at UF, the one at UF at UR.
CubeState pllCube(String arrows) {
  final cube = _solvedStickers();
  final used = <String>{};
  for (final token in arrows.split(' ')) {
    final cycle = token.replaceAll('<>', '>').split('>');
    if (cycle.length < 2) throw FormatException('Not an arrow: "$token"');
    for (var i = 0; i < cycle.length; i++) {
      final from = cycle[i], to = cycle[(i + 1) % cycle.length];
      final known = _topCorners.contains(from) || _topEdges.contains(from);
      if (!known || from.length != to.length || !used.add(from)) {
        throw FormatException('Bad arrow $from to $to in "$arrows"');
      }
      _put(cube, piece: to, at: from, sticker: Face.u, facing: Face.u);
    }
  }
  return CubeState.fromFacelets(cube.join());
}

/// A cube whose last layer is twisted as [picture] shows.
///
/// Five rows of five, looking down at the cube with the front at the bottom:
/// the middle 3x3 is the top face, the outer ring the side stickers. `Y` is a
/// top-colour sticker, `.` anything else.
CubeState ollCube(List<String> picture) {
  if (picture.length != 5 || picture.any((row) => row.length != 5)) {
    throw const FormatException('An OLL picture is 5 rows of 5 characters');
  }
  final cube = _solvedStickers();
  for (final (places, states) in [(_topCorners, 3), (_topEdges, 2)]) {
    var twist = 0;
    for (final at in places) {
      final place = _Place.named(at);
      final up = [
        for (final face in place.faces)
          if (_cell(picture, place.position, face) == 'Y') face,
      ];
      if (up.length != 1) {
        throw FormatException('$at shows ${up.length} top-colour stickers');
      }
      twist += place.faces.indexOf(up.single);
      _put(cube, piece: at, at: at, sticker: Face.u, facing: up.single);
    }
    if (twist % states != 0) {
      throw const FormatException('No real cube can be twisted like this');
    }
  }
  return CubeState.fromFacelets(cube.join());
}

/// A cube on which only the edges at [good] (such as `UL UR`) show the top
/// colour. The corners are all right, which does not matter for 2-look OLL.
CubeState ollEdgesCube(String good) {
  final right = good.split(' ').where((e) => e.isNotEmpty).toList();
  if (right.any((e) => !_topEdges.contains(e)) ||
      right.toSet().length != right.length ||
      right.length.isOdd) {
    throw FormatException('No real cube has just these edges right: "$good"');
  }
  final cube = _solvedStickers();
  for (final at in _topEdges.where((e) => !right.contains(e))) {
    final side = _face(at[1]);
    _put(cube, piece: at, at: at, sticker: Face.u, facing: side);
  }
  return CubeState.fromFacelets(cube.join());
}

String _cell(List<String> picture, Vec position, Face face) =>
    picture[position.$3 + face.normal.$3 + 2][position.$1 + face.normal.$1 + 2];

/// A cube with only the front-right pair unsolved.
///
/// The corner sits at [corner] with its white (cross colour) sticker on
/// [whiteFaces]. The edge sits at [edge] with its front-colour sticker on
/// [frontFaces]. The last layer is filled in arbitrarily.
CubeState f2lCube({
  required String corner,
  required String whiteFaces,
  required String edge,
  required String frontFaces,
}) {
  if (corner != 'DFR' && !_topCorners.contains(corner)) {
    throw FormatException('The corner cannot be at "$corner"');
  }
  if (edge != 'FR' && !_topEdges.contains(edge)) {
    throw FormatException('The edge cannot be at "$edge"');
  }
  final cube = _solvedStickers();
  if (corner != 'DFR') {
    _put(cube, piece: corner, at: 'DFR', sticker: Face.u, facing: Face.d);
  }
  if (edge != 'FR') {
    _put(cube, piece: edge, at: 'FR', sticker: Face.u, facing: Face.f);
  }
  _put(
    cube,
    piece: 'DFR',
    at: corner,
    sticker: Face.d,
    facing: _face(whiteFaces),
  );
  _put(cube, piece: 'FR', at: edge, sticker: Face.f, facing: _face(frontFaces));
  return CubeState.fromFacelets(cube.join());
}

/// Whether [cube] counts as finished after an algorithm of [set].
bool isDone(AlgSet set, CubeState cube) => switch (set) {
  AlgSet.pll => cube.f2lAndLastLayerSolvedUpToAuf,
  AlgSet.oll => cube.f2lSolved && cube.topOriented,
  AlgSet.f2l => cube.f2lSolved,
  AlgSet.ollEdges => cube.f2lSolved && cube.topEdgesOriented,
  AlgSet.pllCorners =>
    cube.f2lSolved && cube.topOriented && cube.topCornersSolvedUpToAuf,
};

/// Text that is equal for two cubes exactly when they show the same case.
///
/// Turning the top layer first never matters. For PLL a last U turn does not
/// matter either, for OLL the permutation, for F2L the whole last layer. The
/// 2-look sets only look at the edges or at the corners.
/// [cube] must have its centres home.
String caseKey(AlgSet set, CubeState cube) {
  final keys = <String>[];
  var c = cube;
  for (var auf = 0; auf < 4; auf++) {
    switch (set) {
      case AlgSet.oll:
        keys.add(_yellow(c, _top));
      case AlgSet.ollEdges:
        keys.add(_yellow(c, _topEdgeStickers));
      case AlgSet.pll || AlgSet.pllCorners:
        final stickers = set == AlgSet.pll ? _top : _topCornerStickers;
        for (var shift = 0; shift < 4; shift++) {
          keys.add([for (final i in stickers) _shifted(c[i], shift)].join());
        }
      case AlgSet.f2l:
        keys.add(_pairStickers(c).join(' '));
    }
    c = c.applyMove(const Move(MoveKind.u));
  }
  keys.sort();
  return keys.first;
}

/// The stickers of the top layer.
final List<int> _top = [
  for (final s in stickerSpots)
    if (s.position.$2 == 1) s.index,
];

final List<int> _topEdgeStickers = [
  for (final i in _top)
    if (stickerSpots[i].isEdge) i,
];

final List<int> _topCornerStickers = [
  for (final i in _top)
    if (stickerSpots[i].isCorner) i,
];

String _yellow(CubeState c, List<int> stickers) =>
    [for (final i in stickers) c[i] == Face.u.index ? 'Y' : '.'].join();

/// The side colours in the order a U turn moves them.
const _ring = [Face.f, Face.l, Face.b, Face.r];

String _shifted(int colour, int shift) {
  final i = _ring.indexOf(Face.values[colour]);
  return i < 0 ? '-' : '${(i + shift) % 4}';
}

Iterable<String> _pairStickers(CubeState c) sync* {
  final pieces = <Vec, List<int>>{};
  for (final s in stickerSpots) {
    pieces.putIfAbsent(s.position, () => []).add(s.index);
  }
  const corner = {Face.d, Face.f, Face.r}, edge = {Face.f, Face.r};
  for (final stickers in pieces.values) {
    final colours = {for (final i in stickers) Face.values[c[i]]};
    final wanted = stickers.length == 3 ? corner : edge;
    if (colours.length == stickers.length && colours.containsAll(wanted)) {
      for (final i in stickers) {
        yield '$i${Face.values[c[i]].letter}';
      }
    }
  }
}

List<String> _solvedStickers() =>
    CubeState.solved().toFacelets().split('').toList();

Face _face(String letter) => Face.values.firstWhere(
  (f) => f.letter == letter,
  orElse: () => throw FormatException('Unknown face "$letter"'),
);

/// A corner or edge position, with its faces listed clockwise.
class _Place {
  _Place(this.faces, this.position);

  factory _Place.named(String name) {
    var faces = [for (final letter in name.split('')) _face(letter)];
    if (faces.length == 3 &&
        dot(faces[0].normal, cross(faces[1].normal, faces[2].normal)) > 0) {
      faces = [faces[0], faces[2], faces[1]];
    }
    var position = (0, 0, 0);
    for (final f in faces) {
      position = sub(position, scale(f.normal, -1));
    }
    return _Place(faces, position);
  }

  final List<Face> faces;
  final Vec position;
}

/// Puts the piece that belongs at [piece] into the position [at], turned so
/// that its [sticker] colour is on the [facing] side.
void _put(
  List<String> cube, {
  required String piece,
  required String at,
  required Face sticker,
  required Face facing,
}) {
  final home = _Place.named(piece).faces;
  final place = _Place.named(at);
  final i = home.indexOf(sticker), j = place.faces.indexOf(facing);
  if (i < 0 || j < 0) {
    throw FormatException('No ${facing.letter} side at "$at"');
  }
  for (var k = 0; k < home.length; k++) {
    final side = place.faces[(j + k) % home.length];
    cube[stickerIndexAt(place.position, side.normal)] =
        home[(i + k) % home.length].letter;
  }
}
