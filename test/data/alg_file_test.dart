/// Checks on the real data file. If any alg, case or name in it is wrong,
/// these fail and so does the build on GitHub.
library;

import 'dart:convert';
import 'dart:io';

import 'package:cube_trainer/core/cube/cube.dart';
import 'package:cube_trainer/core/cube/geometry.dart' show dot;
import 'package:cube_trainer/data/alg_check.dart';
import 'package:cube_trainer/data/alg_library.dart';
import 'package:flutter_test/flutter_test.dart';

import 'answer_key.dart';

final String text = File('assets/algs.json').readAsStringSync();
final AlgLibrary library = AlgLibrary.parse(text);

List<AlgCase> casesOf(AlgSet set) => [
  ...library.cases.where((c) => c.set == set),
];

AlgCase named(String name) =>
    library.cases.singleWhere((c) => c.name == name, orElse: () => fail(name));

/// Which case an alg solves, ignoring turns of the top layer.
String keyOf(AlgSet set, Algorithm alg) =>
    caseKey(set, CubeState.solvedBy(alg));

/// Every alg the app offers, with its case.
final List<(AlgCase, CaseAlg)> offered = [
  for (final c in library.cases)
    for (final a in c.algs) (c, a),
];

void main() {
  group('0. nothing is missing', () {
    test('21 PLL, 57 OLL and 41 F2L cases', () {
      expect(casesOf(AlgSet.pll), hasLength(21));
      expect(casesOf(AlgSet.oll), hasLength(57));
      expect(casesOf(AlgSet.f2l), hasLength(41));
    });

    test('and the 5 cases that only exist in 2-look OLL and PLL', () {
      expect(casesOf(AlgSet.ollEdges), hasLength(3));
      expect(casesOf(AlgSet.pllCorners), hasLength(2));
      expect(library.cases, hasLength(21 + 57 + 41 + 5));
    });

    test('they are exactly the cases a real cube can show', () {
      const reach = {
        AlgSet.pll: [
          "R U R' U' R' F R2 U' R' U' R U R' F'",
          "M2 U M U2 M' U M2",
        ],
        AlgSet.oll: ["R U R' U R U2 R'", "F R U R' U' F'"],
        AlgSet.f2l: ["R U R'", "R U' R'", "F' U F", "F' U' F"],
        AlgSet.ollEdges: ["R U R' U R U2 R'", "F R U R' U' F'"],
        AlgSet.pllCorners: [
          "R U R' U' R' F R2 U' R' U' R U R' F'",
          "M2 U M U2 M' U M2",
        ],
      };
      expect(reach.keys.toSet(), AlgSet.values.toSet());
      for (final MapEntry(key: set, value: algs) in reach.entries) {
        final possible = _reachableCases(set, algs)
          ..remove(caseKey(set, CubeState.solved()));
        final inFile = {for (final c in casesOf(set)) caseKey(set, c.pattern)};
        expect(inFile, possible, reason: set.label);
      }
    });

    test('every case has a main alg and at most two alternates', () {
      for (final c in library.cases) {
        expect(c.algs.length, inInclusiveRange(1, 3), reason: c.name);
      }
    });

    test('no case lists the same moves twice', () {
      for (final c in library.cases) {
        final moves = {for (final a in c.algs) a.moves.toString()};
        expect(moves, hasLength(c.algs.length), reason: c.name);
      }
    });

    test('ids are unique and safe to save in progress.json', () {
      final ids = {for (final c in library.cases) c.id};
      expect(ids, hasLength(library.cases.length));
      const start = {
        AlgSet.pll: 'pll',
        AlgSet.oll: 'oll',
        AlgSet.f2l: 'f2l',
        AlgSet.ollEdges: 'oll-edges',
        AlgSet.pllCorners: 'pll-corners',
      };
      for (final c in library.cases) {
        expect(c.id, matches(RegExp('^${start[c.set]}(-[a-z0-9]+)+\$')));
      }
    });
  });

  group('1. every alg really solves its case', () {
    test('doing an alg backwards and then forwards solves the cube', () {
      for (final (c, a) in offered) {
        final cube = CubeState.solved().apply(a.moves.inverse).apply(a.moves);
        expect(cube.isSolved, isTrue, reason: '${c.name}: ${a.text}');
      }
    });

    test('OLL: F2L stays solved and the whole top is oriented', () {
      for (final (c, a) in offered.where((o) => o.$1.set == AlgSet.oll)) {
        final why = '${c.name}: ${a.text}';
        expect(c.pattern.topOriented, isFalse, reason: why);
        expect(
          CubeState.solved().apply(a.moves).f2lSolved,
          isTrue,
          reason: why,
        );
        expect(_fromSomeAngle(c, a, (cube) => cube.topOriented), why);
      }
    });

    test('PLL: the top stays oriented and the last layer is solved', () {
      for (final (c, a) in offered.where((o) => o.$1.set == AlgSet.pll)) {
        final why = '${c.name}: ${a.text}';
        final effect = CubeState.solved().apply(a.moves);
        expect(effect.f2lSolved, isTrue, reason: why);
        expect(effect.topOriented, isTrue, reason: why);
        expect(_fromSomeAngle(c, a, (cube) => cube.isSolvedUpToAuf), why);
      }
    });

    test('F2L: the front-right pair is solved, nothing else is touched', () {
      for (final (c, a) in offered.where((o) => o.$1.set == AlgSet.f2l)) {
        final why = '${c.name}: ${a.text}';
        final effect = CubeState.solved().apply(a.moves);
        expect(effect.crossSolved, isTrue, reason: why);
        expect(CubeState.solvedBy(a.moves).unsolvedSlots, {'FR'}, reason: why);
        expect(_fromSomeAngle(c, a, (cube) => cube.f2lSolved), why);
      }
    });

    test('2-look: the edges or corners are solved, F2L stays solved', () {
      for (final (c, a) in offered) {
        final why = '${c.name}: ${a.text}';
        final effect = CubeState.solved().apply(a.moves);
        if (c.set == AlgSet.ollEdges) {
          expect(effect.f2lSolved, isTrue, reason: why);
          expect(c.pattern.topEdgesOriented, isFalse, reason: why);
          expect(_fromSomeAngle(c, a, (cube) => cube.topEdgesOriented), why);
        } else if (c.set == AlgSet.pllCorners) {
          expect(effect.f2lSolved && effect.topOriented, isTrue, reason: why);
          expect(c.pattern.topCornersSolvedUpToAuf, isFalse, reason: why);
          expect(
            _fromSomeAngle(c, a, (cube) => cube.topCornersSolvedUpToAuf),
            why,
          );
        }
      }
    });

    test('only these printed algs are broken, and they really do fail', () {
      expect(
        [for (final (c, a) in library.broken) '${c.name}: ${a.text}'],
        [
          "Both in slot 1: y' (L' U L) U (L' U' L U2' L' U L)",
          "Both in slot 2: y' (L' U L) U' (L' U2' L U' L' U L)",
        ],
      );
      for (final (_, a) in library.broken) {
        expect(a.markedBroken, isNotNull);
        expect(a.problem, 'Works on the back-left slot, not front-right.');
      }
    });
  });

  test('2. no two cases show the same pattern', () {
    for (final set in AlgSet.values) {
      final seen = <String, String>{};
      for (final c in casesOf(set)) {
        final other = seen[caseKey(set, c.pattern)];
        expect(other, isNull, reason: '${c.name} is the same case as $other');
        seen[caseKey(set, c.pattern)] = c.name;
      }
    }
  });

  test('3. every alternate solves the same case as its main alg', () {
    for (final c in library.cases) {
      final main = keyOf(c.set, c.algs.first.moves);
      expect(main, caseKey(c.set, c.pattern), reason: c.name);
      for (final alternate in c.algs.skip(1)) {
        final why = '${c.name}: ${alternate.text}';
        expect(keyOf(c.set, alternate.moves), main, reason: why);
      }
    }
  });

  group('4. names match their standard pattern', () {
    test('every name belongs to the pattern in the answer key', () {
      final key = <String, CubeState>{
        for (final MapEntry(key: name, value: arrows) in pllKey.entries)
          name: pllCube(arrows),
        for (final (i, picture) in ollKey.indexed)
          'OLL ${i + 1}': ollCube(picture.split(' ')),
        for (final MapEntry(key: name, value: p) in f2lKey.entries)
          name: f2lCube(
            corner: p.$1,
            whiteFaces: p.$2,
            edge: p.$3,
            frontFaces: p.$4,
          ),
        for (final MapEntry(key: name, value: good) in ollEdgesKey.entries)
          name: ollEdgesCube(good),
        for (final MapEntry(key: name, value: arrows) in pllCornersKey.entries)
          name: pllCube(arrows),
      };
      expect({for (final c in library.cases) c.name}, key.keys.toSet());
      for (final c in library.cases) {
        expect(
          caseKey(c.set, c.pattern),
          caseKey(c.set, key[c.name]!),
          reason: c.name,
        );
      }
    });

    test('J Perm nicknames are on the right OLL cases', () {
      final nicknamed = {for (final c in library.cases) ?c.nickname: c};
      expect(nicknamed.keys.toSet(), nicknameKey.keys.toSet());
      for (final MapEntry(key: name, value: c) in nicknamed.entries) {
        final alg = Algorithm.parse(nicknameKey[name]!);
        expect(c.set, AlgSet.oll);
        expect(keyOf(c.set, alg), caseKey(c.set, c.pattern), reason: name);
      }
    });

    test('T swaps the right corners and the left and right edges', () {
      // The example from the plan, spelled out on the cube itself.
      final t = pllCube(pllKey['T']!);
      final solved = CubeState.solved();
      Set<int> moved(CubeState c) => {
        for (final s in stickerSpots)
          if (c[s.index] != solved[s.index]) s.index,
      };
      // After the swap only the sides of UBR, UFR, UL and UR look different.
      expect(
        {for (final i in moved(t)) _placeOf(i)},
        {'UBR', 'UFR', 'UL', 'UR'},
      );
      expect(caseKey(AlgSet.pll, t), caseKey(AlgSet.pll, named('T').pattern));
    });

    test('the G perms, easily mixed up, undo and mirror each other', () {
      Algorithm main(String name) => named(name).algs.first.moves;
      // The same alg with left and right hands, seen from behind.
      Algorithm mirrored(Algorithm alg) =>
          Algorithm([for (final m in alg.moves) m.inverse]);
      String key(Algorithm alg) => keyOf(AlgSet.pll, alg);
      String is_(String name) => caseKey(AlgSet.pll, named(name).pattern);
      expect(key(main('Ga').inverse), is_('Gb'), reason: 'Gb undoes Ga');
      expect(key(main('Gc').inverse), is_('Gd'), reason: 'Gd undoes Gc');
      expect(key(mirrored(main('Ga'))), is_('Gc'), reason: 'Gc mirrors Ga');
      expect(key(mirrored(main('Gb'))), is_('Gd'), reason: 'Gd mirrors Gb');
    });

    test('OLL: the top face has the shape the group is named after', () {
      // What each name looks like from above, in any rotation or mirror image.
      const shapes = {
        'Dot': [
          '... .Y. ...',
          'Y.. .Y. ...',
          'Y.Y .Y. ...',
          'Y.. .Y. ..Y',
          'Y.Y .Y. Y.Y',
        ],
        'Cross': ['.Y. YYY .Y.', 'YY. YYY .Y.', 'YYY YYY .Y.', 'YY. YYY .YY'],
        'Corners Oriented': ['YYY YY. Y.Y', 'Y.Y YYY Y.Y'],
        'I Shape': ['... YYY ...'],
        'Small L Shape': ['.Y. YY. ...'],
        'Square Shape': ['YY. YY. ...'],
        'P Shape': ['YY. YY. Y..'],
        'W Shape': ['.YY YY. Y..'],
        'T Shape': ['Y.. YYY Y..'],
        'C Shape': ['YY. .Y. YY.'],
        'Knight Move Shape': ['Y.. YYY ...'],
        'Small Lightning Bolt': ['.YY YY. ...'],
        'Big Lightning Bolt': ['Y.. YYY ..Y'],
        'Fish Shape': ['.Y. YY. ..Y', 'YY. YY. ..Y'],
        'Awkward Shape': ['.YY YY. ..Y'],
      };
      for (final c in casesOf(AlgSet.oll)) {
        final allowed = {
          for (final shape in shapes[c.group]!) ..._turnsAndMirrors(shape),
        };
        final top = [for (var i = 0; i < 9; i++) c.pattern[i] == 0 ? 'Y' : '.'];
        expect(allowed, contains(top.join()), reason: '${c.name}: ${c.group}');
      }
    });

    test('F2L: the pair is where the group name says it is', () {
      const top = {
        'UBL': 0, 'UB': 1, 'UBR': 2, 'UL': 3, //
        'UR': 5, 'UFL': 6, 'UF': 7, 'UFR': 8,
      };
      final cases = (jsonDecode(text) as Map)['cases'] as List;
      for (final c in casesOf(AlgSet.f2l)) {
        final place = cases.singleWhere((j) => j['id'] == c.id)['pattern'];
        final corner = top[place['corner']], edge = top[place['edge']];
        final expected = switch ((corner, edge)) {
          (null, null) => 'Both in slot',
          (null, _) => 'Corner in slot',
          (_, null) => 'Edge in slot',
          (final corner?, _) when c.pattern[corner] == Face.d.index =>
            'White up',
          (final corner?, final edge?) =>
            c.pattern[corner] == c.pattern[edge]
                ? 'Top colours match'
                : 'Top colours differ',
        };
        expect(c.group, expected, reason: c.name);
        expect(c.name, startsWith('$expected '));
      }
    });
  });

  group('sources', () {
    test('every alg names its site and page, on a trusted site', () {
      const trusted = {
        'J Perm': 'jperm.net',
        'CubeSkills': 'cubeskills.com',
        'SpeedCubeDB': 'speedcubedb.com',
        'SpeedSolving wiki': 'speedsolving.com',
      };
      for (final s in library.sources) {
        final host = Uri.parse(s.linkedFrom ?? s.url).host;
        expect(host.replaceFirst('www.', ''), trusted[s.site], reason: s.title);
        expect(Uri.parse(s.url).isScheme('https'), isTrue);
      }
      final used = {for (final (_, a) in offered) a.source};
      expect(used, library.sources.toSet(), reason: 'a source is never used');
    });

    test('the README lists every page', () {
      final readme = File('README.md').readAsStringSync();
      for (final s in library.sources) {
        expect(readme, contains('](${s.url})'), reason: s.title);
      }
    });

    test('each main alg is checked against a picture from another site', () {
      final from = (jsonDecode(text) as Map)['patternsFrom'] as Map;
      final ids = (jsonDecode(text) as Map)['sources'] as Map;
      for (final c in library.cases) {
        // The five 2-look cases are too simple to need a picture: the test
        // above shows that there are no others.
        if (!from.containsKey(c.set.name)) {
          expect(c.set, isIn([AlgSet.ollEdges, AlgSet.pllCorners]));
          continue;
        }
        final pictureSite = ids[from[c.set.name]]['site'];
        expect(c.algs.first.source.site, isNot(pictureSite), reason: c.name);
      }
    });
  });

  test('5. the checks notice a single wrong, missing or swapped move', () {
    var tried = 0;
    final missed = <String>[], stillRight = <String>[];
    for (final (c, a) in offered) {
      for (final typo in _typos(a.moves)) {
        tried++;
        if (problemWith(typo, c.set, c.pattern) != null) continue;
        // Only fine if the typo happens to be another correct alg: R U R' and
        // R U2 R' put in the same pair, picked up from a different angle.
        final same = keyOf(c.set, typo) == caseKey(c.set, c.pattern);
        (same ? stillRight : missed).add('${c.name}: ${a.text} as $typo');
      }
    }
    expect(missed, isEmpty);
    expect(tried, greaterThan(10000));
    expect(stillRight.length, lessThan(10), reason: stillRight.join('\n'));
  });
}

/// The name of the alg if it reaches [goal] from at least one of the four ways
/// the top layer can be turned first, so that a failure shows which alg it was.
String _fromSomeAngle(AlgCase c, CaseAlg a, bool Function(CubeState) goal) {
  for (final auf in ['', 'U', 'U2', "U'"]) {
    if (goal(c.pattern.applyText(auf).apply(a.moves))) {
      return '${c.name}: ${a.text}';
    }
  }
  return 'fails from every angle';
}

/// The piece a sticker is on, e.g. `UFR`.
String _placeOf(int index) {
  final (x, y, z) = stickerSpots[index].position;
  return [
    if (y != 0) y > 0 ? 'U' : 'D',
    if (z != 0) z > 0 ? 'F' : 'B',
    if (x != 0) x > 0 ? 'R' : 'L',
  ].join();
}

/// Starts solved and keeps applying [algs] from every angle until no new case
/// turns up.
Set<String> _reachableCases(AlgSet set, List<String> algs) {
  final found = {caseKey(set, CubeState.solved())};
  final todo = [CubeState.solved()];
  while (todo.isNotEmpty) {
    var cube = todo.removeLast();
    for (var auf = 0; auf < 4; auf++) {
      cube = cube.applyText('U');
      for (final alg in algs) {
        final next = cube.applyText(alg);
        if (found.add(caseKey(set, next))) todo.add(next);
      }
    }
  }
  return found;
}

Set<String> _turnsAndMirrors(String shape) {
  var s = shape.replaceAll(' ', '');
  final all = <String>{};
  for (var i = 0; i < 4; i++) {
    s = [
      for (final j in const [6, 3, 0, 7, 4, 1, 8, 5, 2]) s[j],
    ].join();
    all.add(s);
    all.add(
      [
        for (final j in const [2, 1, 0, 5, 4, 3, 8, 7, 6]) s[j],
      ].join(),
    );
  }
  return all;
}

/// [alg] with one mistake: a move left out, turned by the wrong amount, or
/// swapped with the next one. Only turns that matter: U turns and whole-cube
/// turns at the ends just change the angle.
Iterable<Algorithm> _typos(Algorithm alg) sync* {
  final m = alg.moves;
  bool matters(Move x) => !x.kind.isRotation && x.kind != MoveKind.u;
  final first = m.indexWhere(matters), last = m.lastIndexWhere(matters);
  for (var i = first; i <= last; i++) {
    yield Algorithm([...m.take(i), ...m.skip(i + 1)]);
    for (var turns = 1; turns <= 3; turns++) {
      if (turns == m[i].turns) continue;
      yield Algorithm([...m.take(i), Move(m[i].kind, turns), ...m.skip(i + 1)]);
    }
    // R L is the same as L R, so only swap faces that are not opposite.
    if (i < last && dot(m[i].kind.axis, m[i + 1].kind.axis) == 0) {
      yield Algorithm([...m.take(i), m[i + 1], m[i], ...m.skip(i + 2)]);
    }
  }
}
