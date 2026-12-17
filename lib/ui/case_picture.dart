import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../core/cube/cube.dart';
import 'theme.dart';

/// A picture of a case, drawn from the simulator, so it always shows the real
/// cube: F2L from the front right, everything else from above with the side
/// stickers as thin bars. Stickers that don't matter for [set] are grey.
class CasePicture extends StatelessWidget {
  const CasePicture(
    this.set,
    this.cube, {
    super.key,
    required this.label,
    this.size = 120,
  });

  final AlgSet set;
  final CubeState cube;

  /// What a screen reader says, e.g. "T perm".
  final String label;

  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label: label,
    child: CustomPaint(
      size: Size.square(size),
      painter: set == AlgSet.f2l
          ? _CornerViewPainter(cube)
          : _TopViewPainter(set, cube),
    ),
  );
}

/// The colour of every sticker, or null where it does not matter.
List<Face?> _shown(AlgSet set, CubeState cube) {
  // Pieces of the last layer: the ones with yellow on them.
  final lastLayer = {
    for (final spot in stickerSpots)
      if (cube[spot.index] == Face.u.index) spot.position,
  };
  return [
    for (final spot in stickerSpots)
      if (switch (set) {
        AlgSet.pll => true,
        AlgSet.oll => cube[spot.index] == Face.u.index,
        AlgSet.ollEdges => cube[spot.index] == Face.u.index && !spot.isCorner,
        AlgSet.pllCorners => cube[spot.index] == Face.u.index || !spot.isEdge,
        AlgSet.f2l => spot.isCentre || !lastLayer.contains(spot.position),
      })
        Face.values[cube[spot.index]]
      else
        null,
  ];
}

const _bar = .065, _space = .022; // side stickers, and the gap to the top face
const _cell = (1 - 2 * (_bar + _space)) / 3;

/// Every sticker of the top layer: where it goes in a 1 x 1 picture with the
/// front at the bottom, and its colour (null if it does not matter).
List<(Rect, Face?)> topView(AlgSet set, CubeState cube) {
  final shown = _shown(set, cube);
  return [
    for (final spot in stickerSpots)
      if (spot.position.$2 == 1) (_place(spot), shown[spot.index]),
  ];
}

Rect _place(StickerSpot spot) {
  final (x, _, z) = spot.position;
  final cell = Rect.fromLTWH(
    _bar + _space + (x + 1) * _cell,
    _bar + _space + (z + 1) * _cell,
    _cell,
    _cell,
  ).deflate(.012);
  return switch (spot.normal) {
    (0, 1, 0) => cell,
    (0, _, -1) => Rect.fromLTRB(cell.left, 0, cell.right, _bar),
    (0, _, 1) => Rect.fromLTRB(cell.left, 1 - _bar, cell.right, 1),
    (-1, _, _) => Rect.fromLTRB(0, cell.top, _bar, cell.bottom),
    _ => Rect.fromLTRB(1 - _bar, cell.top, 1, cell.bottom),
  };
}

/// The stickers of the top, right and front of an F2L case: their four corners
/// in a 1 x 1 picture, and their colour (null if it does not matter).
List<(List<Offset>, Face?)> cornerView(CubeState cube) {
  final shown = _shown(AlgSet.f2l, cube);
  return [
    for (final spot in stickerSpots)
      if (const [Face.u, Face.r, Face.f].contains(spot.face))
        (_outline(spot), shown[spot.index]),
  ];
}

List<Offset> _outline(StickerSpot spot) {
  final (x, y, z) = spot.position;
  return [
    for (final (a, b) in const [(-.5, -.5), (.5, -.5), (.5, .5), (-.5, .5)])
      switch (spot.face) {
        Face.u => _project(x + a, 1.5, z + b),
        Face.r => _project(1.5, y + a, z + b),
        _ => _project(x + a, y + b, 1.5),
      },
  ];
}

/// Where a point of the cube (each axis -1.5 to 1.5) lands in the picture, seen
/// from the front, a bit from the right and from above, without perspective.
Offset _project(double x, double y, double z) {
  const turn = 40 * pi / 180, tilt = 30 * pi / 180;
  final across = x * cos(turn) - z * sin(turn);
  final towards = x * sin(turn) + z * cos(turn);
  final up = y * cos(tilt) - towards * sin(tilt);
  // The outline is widest at the left and right corners of the cube, and
  // highest between the near and the far corner.
  final halfWidth = 1.5 * (cos(turn) + sin(turn));
  final halfHeight = 1.5 * (cos(tilt) + (cos(turn) + sin(turn)) * sin(tilt));
  final scale = .5 / max(halfWidth, halfHeight);
  return Offset(.5 + across * scale, .5 - up * scale);
}

Paint _fill(Face? face) =>
    Paint()..color = face == null ? hiddenSticker : stickerColor(face);

class _TopViewPainter extends CustomPainter {
  const _TopViewPainter(this.set, this.cube);

  final AlgSet set;
  final CubeState cube;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final body = Rect.fromLTWH(0, 0, s, s).deflate((_bar + _space / 2) * s);
    canvas.drawRRect(
      RRect.fromRectAndRadius(body, Radius.circular(.035 * s)),
      Paint()..color = cubeBody,
    );
    for (final (place, face) in topView(set, cube)) {
      final rect = Rect.fromLTRB(
        place.left * s,
        place.top * s,
        place.right * s,
        place.bottom * s,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(.022 * s)),
        _fill(face),
      );
    }
  }

  @override
  bool shouldRepaint(_TopViewPainter old) => old.set != set || old.cube != cube;
}

class _CornerViewPainter extends CustomPainter {
  const _CornerViewPainter(this.cube);

  final CubeState cube;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    Path shape(List<Offset> corners, double grow) {
      final middle = corners.reduce((a, b) => a + b) / 4;
      return Path()..addPolygon([
        for (final c in corners) (middle + (c - middle) * grow) * s,
      ], true);
    }

    final stickers = cornerView(cube);
    final body = Paint()..color = cubeBody;
    for (final (corners, _) in stickers) {
      canvas.drawPath(shape(corners, 1.02), body);
    }
    for (final (corners, face) in stickers) {
      // The outline in the same colour rounds the corners off.
      final fill = _fill(face), path = shape(corners, .8);
      canvas.drawPath(path, fill);
      canvas.drawPath(
        path,
        Paint()
          ..color = fill.color
          ..style = PaintingStyle.stroke
          ..strokeWidth = .022 * s
          ..strokeJoin = StrokeJoin.round,
      );
    }
  }

  @override
  bool shouldRepaint(_CornerViewPainter old) => old.cube != cube;
}
