import '../core/cube/cube.dart';

const _slotNames = {
  'FR': 'front-right',
  'FL': 'front-left',
  'BL': 'back-left',
  'BR': 'back-right',
};

/// Reads [text] and checks it with [problemWith]. The moves are empty if it
/// can't be read.
(Algorithm, String?) readAlg(String text, AlgSet set, CubeState pattern) {
  try {
    final moves = Algorithm.parse(text);
    return (moves, problemWith(moves, set, pattern));
  } on FormatException catch (e) {
    return (
      Algorithm.empty,
      "Can't be read: unknown move '${text[e.offset!]}'.",
    );
  }
}

/// Runs [alg] on the simulator and says, in plain words, why it does not solve
/// the case that [pattern] shows. Null means it does.
///
/// [pattern] must come from somewhere other than the alg itself: "undo the alg,
/// then do it" ends solved for any alg, so it could never catch a wrong one.
String? problemWith(Algorithm alg, AlgSet set, CubeState pattern) {
  if (alg.isEmpty) return 'Has no moves.';
  var start = pattern;
  for (var auf = 0; auf < 4; auf++) {
    if (isDone(set, start.apply(alg))) return null;
    start = start.applyMove(const Move(MoveKind.u));
  }
  // It failed from all four angles. The cube it does solve shows why.
  final solves = CubeState.solvedBy(alg);
  if (set == AlgSet.f2l) {
    if (!solves.crossSolved) return 'Breaks the cross.';
    final slots = solves.unsolvedSlots.toList()..sort();
    if (slots.any((slot) => slot != 'FR')) {
      final names = slots.map((slot) => _slotNames[slot]).join(' and ');
      final plural = slots.length > 1 ? 's' : '';
      return 'Works on the $names slot$plural, not front-right.';
    }
  } else if (!solves.f2lSolved) {
    return 'Breaks F2L.';
  } else if ((set == AlgSet.pll || set == AlgSet.pllCorners) &&
      !solves.topOriented) {
    return 'Twists the last layer.';
  }
  return 'Solves a different case.';
}
