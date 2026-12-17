/// One line on how to recognise a case.
///
/// Worked out from the cube in the picture, not written by hand, so a tip can
/// never say something the picture does not show.
library;

import 'cases.dart';
import 'cube_state.dart';
import 'geometry.dart';

/// How to recognise the case of [set] on [cube], held as in its picture.
String caseTip(AlgSet set, CubeState cube) => switch (set) {
  AlgSet.pll => _pllTip(cube),
  AlgSet.oll => _ollTip(cube),
  AlgSet.f2l => _f2lTip(cube),
  AlgSet.ollEdges => _ollEdgesTip(cube),
  AlgSet.pllCorners => _pllCornersTip(cube),
};

/// The sides in the order they are named, clockwise seen from above.
const _sides = [Face.f, Face.l, Face.b, Face.r];

Face _next(Face side, [int steps = 1]) =>
    _sides[(_sides.indexOf(side) + steps) % 4];

String _at(Face side) => switch (side) {
  Face.f => 'in front',
  Face.b => 'at the back',
  Face.l => 'on the left',
  _ => 'on the right',
};

String _word(Face side) => switch (side) {
  Face.f => 'front',
  Face.b => 'back',
  Face.l => 'left',
  _ => 'right',
};

/// "in front", "in front and at the back", "on the left, in front and ...".
String _list(Iterable<String> items) {
  final all = items.toList();
  if (all.length < 2) return all.join();
  return '${all.take(all.length - 1).join(', ')} and ${all.last}';
}

/// The top stickers of [side], left to right as you face that side.
List<int> _row(CubeState cube, Face side) => [
  for (var col = 0; col < 3; col++) cube.sticker(side, 0, col),
];

String _pllTip(CubeState cube) {
  final bars = <Face>[], headlights = <Face>[];
  // Two matching stickers next to each other: the side they are on, and the
  // neighbouring side whose corner they reach.
  final blocks = <(Face, Face)>[];
  for (final side in _sides) {
    final [a, b, c] = _row(cube, side);
    if (a == b && b == c) {
      bars.add(side);
    } else if (a == c) {
      headlights.add(side);
    } else if (a == b) {
      blocks.add((side, _next(side)));
    } else if (b == c) {
      blocks.add((side, _next(side, 3)));
    }
  }

  if (headlights.length == 4) {
    final [corner, middle, _] = _row(cube, Face.f);
    final opposite = _next(Face.values[corner], 2).index == middle;
    return opposite
        ? 'Headlights on every side, with the opposite colour between them.'
        : 'Headlights on every side, with a neighbouring colour between them.';
  }
  if (headlights.length == 3) {
    final facing = _next(bars.single, 2);
    final middle = cube.sticker(facing, 0, 1);
    final match = headlights.firstWhere(
      (side) => cube.sticker(side, 0, 0) == middle,
    );
    return 'Bar ${_at(bars.single)}, headlights on the other sides. The '
        '${_word(facing)} middle matches the headlights ${_at(match)}.';
  }
  if (blocks.length == 4) {
    final left = blocks.first.$2 == _next(blocks.first.$1);
    return 'A block of two on every side, always on the '
        '${left ? 'left' : 'right'} as you face it.';
  }

  final mark = bars.firstOrNull ?? headlights.firstOrNull;
  if (mark == null) {
    if (blocks.isEmpty) return 'Every side shows three different colours.';
    final [(sideA, endA), (sideB, endB)] = blocks;
    return sideA == endB && sideB == endA
        ? 'No headlights. Two blocks of two meet at the '
              '${_corner(sideA, sideB)} corner.'
        : 'No headlights. Blocks of two at opposite corners: '
              '${_corner(sideA, endA)} and ${_corner(sideB, endB)}.';
  }

  final bar = bars.isNotEmpty;
  final start = '${bar ? 'Bar' : 'Headlights'} ${_at(mark)}';
  final them = bar ? 'it' : 'them';
  if (blocks.isEmpty) return '$start, and nothing else matches.';
  if (blocks.length == 3) {
    final touching = blocks.firstWhere((b) => b.$2 == mark).$1;
    return '$start, a block of two on every other side. The block '
        '${_at(touching)} touches the bar.';
  }
  if (blocks.length == 2) {
    final [(sideA, endA), (sideB, _)] = blocks;
    return endA == mark
        ? '$start, with a block of two next to $them ${_at(sideA)} and '
              '${_at(sideB)}.'
        : '$start. Two blocks of two meet at the ${_corner(sideA, sideB)} '
              'corner.';
  }
  final (side, end) = blocks.single;
  if (end == mark) {
    return '$start, with a block of two next to $them ${_at(side)}.';
  }
  return side == _next(mark, 2)
      ? '$start. Block of two on the opposite side, towards the ${_word(end)}.'
      : '$start. Block of two ${_at(side)}, away from $them.';
}

/// "front left": front or back always comes first.
String _corner(Face a, Face b) =>
    a == Face.f || a == Face.b ? '${_word(a)} ${_word(b)}' : _corner(b, a);

String _ollTip(CubeState cube) {
  final bars = <Face>[], headlights = <Face>[], blocks = <Face>[];
  // Yellow corners that are alone on their side: the side they face, and the
  // neighbouring side whose corner it is.
  final singles = <(Face, Face)>[];
  for (final side in _sides) {
    final [a, b, c] = [for (final s in _row(cube, side)) s == Face.u.index];
    if (a && b && c) {
      bars.add(side);
    } else if (a && c) {
      headlights.add(side);
    } else if (b && (a || c)) {
      blocks.add(side);
    } else if (a || c) {
      singles.add((side, _next(side, a ? 1 : 3)));
    }
  }
  final strong = [
    if (bars.isNotEmpty) '${_many('bar', bars)} ${_places(bars)}',
    if (headlights.isNotEmpty) 'headlights ${_places(headlights)}',
    if (blocks.isNotEmpty)
      '${_many('block', blocks)} of two ${_places(blocks)}',
  ];
  final goodEdges = [
    for (final side in _sides)
      if (cube.sticker(side, 0, 1) != Face.u.index) side,
  ];
  if (strong.isEmpty && singles.isEmpty) {
    if (goodEdges.isEmpty) return 'All four corners are yellow on top.';
    final opposite = goodEdges[1] == _next(goodEdges[0], 2);
    return 'All four corners are yellow on top. The two missing edges are '
        '${opposite ? 'opposite' : 'next to'} each other.';
  }
  if (singles.length == 3) {
    // Sune and Antisune: each other's mirror image.
    final right = singles.first.$2 == _next(singles.first.$1, 3);
    return 'Only one corner is yellow on top. The others show yellow at the '
        '${right ? 'right' : 'left'} end of a side, as you face it.';
  }
  return [
    if (strong.isNotEmpty) 'Yellow ${_list(strong)}.',
    if (singles.isNotEmpty)
      _sentence([
        for (final (side, end) in singles)
          'the ${_corner(side, end)} corner faces '
              '${side == Face.f || side == Face.b ? 'the ' : ''}${_word(side)}',
      ])
    else if (_hasMirrorTwin(cube))
      goodEdges.isEmpty
          ? 'The yellow corner on top is at the ${_topCorner(cube)}.'
          : 'The yellow edges on top are ${_places(goodEdges)}.',
  ].join(' ');
}

String _sentence(List<String> parts) {
  final text = _list(parts);
  return '${text[0].toUpperCase()}${text.substring(1)}.';
}

/// Where the first corner with yellow on top is.
String _topCorner(CubeState cube) {
  for (final (row, col, name) in const [
    (2, 0, 'front left'),
    (2, 2, 'front right'),
    (0, 0, 'back left'),
    (0, 2, 'back right'),
  ]) {
    if (cube.sticker(Face.u, row, col) == Face.u.index) return name;
  }
  return 'missing';
}

/// Whether the mirror image of this OLL is a different case. The two are easy
/// to mix up, so their tips need to say more.
bool _hasMirrorTwin(CubeState cube) {
  final mirrored = [
    for (final spot in stickerSpots)
      if (spot.position case (final x, final y, final z))
        Face
            .values[cube[stickerIndexAt(
              (-x, y, z),
              (-spot.normal.$1, spot.normal.$2, spot.normal.$3),
            )]]
            .letter,
  ];
  return caseKey(AlgSet.oll, cube) !=
      caseKey(AlgSet.oll, CubeState.fromFacelets(mirrored.join()));
}

String _many(String word, List<Face> sides) =>
    sides.length == 1 ? word : '${word}s';

String _places(List<Face> sides) => _list(sides.map(_at));

String _f2lTip(CubeState cube) {
  final corner = _find(cube, const {Face.d, Face.f, Face.r});
  final edge = _find(cube, const {Face.f, Face.r});
  final white = corner.entries.firstWhere((e) => e.value == Face.d).key;
  final inSlot = !corner.containsKey(Face.u);
  final cornerText = switch (white) {
    Face.u => 'Corner above its slot, white up',
    Face.d => 'Corner in its slot, the right way round',
    _ => 'Corner ${inSlot ? 'in' : 'above'} its slot, white ${_at(white)}',
  };
  if (!edge.containsKey(Face.u)) {
    final right = edge[Face.f] == Face.f;
    return '$cornerText. Edge in its slot, '
        '${right ? 'the right way round' : 'flipped'}.';
  }
  final side = edge.keys.firstWhere((f) => f != Face.u);
  final top = edge[Face.u]!;
  if (inSlot || white == Face.u) {
    return '$cornerText. Edge ${_at(side)}, with the ${_word(top)} colour up.';
  }
  final match = corner[Face.u] == top;
  return '$cornerText. Edge ${_at(side)}, and the two top colours '
      '${match ? 'match' : 'differ'}.';
}

/// Where the piece with these [colours] is: which side shows which colour.
Map<Face, Face> _find(CubeState cube, Set<Face> colours) {
  final pieces = <Vec, Map<Face, Face>>{};
  for (final spot in stickerSpots) {
    (pieces[spot.position] ??= {})[spot.face] = Face.values[cube[spot.index]];
  }
  return pieces.values.firstWhere(
    (p) => p.length == colours.length && p.values.toSet().containsAll(colours),
  );
}

String _ollEdgesTip(CubeState cube) {
  final good = [
    for (final side in _sides)
      if (cube.sticker(side, 0, 1) != Face.u.index) side,
  ];
  if (good.isEmpty) {
    return 'No yellow edges on top, only the centre. Ignore the corners.';
  }
  return good.length == 2 && good[1] == _next(good[0], 2)
      ? 'Two yellow edges opposite each other make a line. Ignore the corners.'
      : 'Two yellow edges next to each other make an L. Ignore the corners.';
}

String _pllCornersTip(CubeState cube) {
  final headlights = [
    for (final side in _sides)
      if (_row(cube, side) case [final a, _, final c] when a == c) side,
  ];
  return headlights.isEmpty
      ? 'No headlights on any side. Ignore the edges.'
      : 'Headlights ${_places(headlights)} only. Ignore the edges.';
}
