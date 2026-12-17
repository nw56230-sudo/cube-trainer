import 'package:material_ui/material_ui.dart';

import '../core/cube/cube.dart';
import 'theme.dart';

/// The top of a cube seen from above, with its side stickers as thin bars.
/// Drawn from the simulator, so it always shows the real case.
class CasePicture extends StatelessWidget {
  const CasePicture(
    this.cube, {
    super.key,
    required this.label,
    this.size = 120,
    this.onlyTop = false,
  });

  final CubeState cube;

  /// What a screen reader says, e.g. "PLL T".
  final String label;

  final double size;

  /// Grey out everything but the top colour, as in OLL.
  final bool onlyTop;

  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label: label,
    child: CustomPaint(
      size: Size.square(size),
      painter: _TopViewPainter(topView(cube, onlyTop: onlyTop)),
    ),
  );
}

const _bar = .065, _space = .022; // side stickers, and the gap to the top face
const _cell = (1 - 2 * (_bar + _space)) / 3;

/// Every sticker of the top layer: where it goes in a 1 x 1 picture with the
/// front at the bottom, and its colour (null if [onlyTop] hides it).
List<(Rect, Face?)> topView(CubeState cube, {bool onlyTop = false}) => [
  for (final spot in stickerSpots)
    if (spot.position.$2 == 1)
      (
        _place(spot),
        onlyTop && cube[spot.index] != Face.u.index
            ? null
            : Face.values[cube[spot.index]],
      ),
];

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

class _TopViewPainter extends CustomPainter {
  const _TopViewPainter(this.stickers);

  final List<(Rect, Face?)> stickers;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final body = Rect.fromLTWH(0, 0, s, s).deflate((_bar + _space / 2) * s);
    canvas.drawRRect(
      RRect.fromRectAndRadius(body, Radius.circular(.035 * s)),
      Paint()..color = cubeBody,
    );
    for (final (place, face) in stickers) {
      final rect = Rect.fromLTRB(
        place.left * s,
        place.top * s,
        place.right * s,
        place.bottom * s,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(.022 * s)),
        Paint()..color = face == null ? hiddenSticker : stickerColor(face),
      );
    }
  }

  @override
  bool shouldRepaint(_TopViewPainter old) => old.stickers != stickers;
}
