import 'dart:convert';

import 'package:cube_trainer/core/cube/cube.dart';
import 'package:cube_trainer/data/alg_library.dart';
import 'package:flutter_test/flutter_test.dart';

const tPerm = "R U R' U' R' F R2 U' R' U' R U R' F'";

/// A data file with one case in it.
String file({
  String set = 'pll',
  Object pattern = 'UFR<>UBR UL<>UR',
  List<Object> algs = const [tPerm],
}) => jsonEncode({
  'sources': {
    'page': {'site': 'J Perm', 'title': 'PLL', 'url': 'https://jperm.net/pll'},
  },
  'cases': [
    {
      'id': 'the-case',
      'set': set,
      'name': 'T',
      'group': 'Adjacent',
      'pattern': pattern,
      'algs': [
        for (final a in algs) a is String ? {'text': a, 'source': 'page'} : a,
      ],
    },
  ],
});

const sunePicture = ['.Y...', '..Y.Y', '.YYY.', '.YY..', '...Y.'];
const easyPair = {
  'corner': 'UFR',
  'whiteFaces': 'R',
  'edge': 'UB',
  'frontFaces': 'U',
};

/// Loads a file holding only [alg] and returns why it was refused, if it was.
String? problemWith(String alg, {String set = 'pll', Object? pattern}) {
  final library = AlgLibrary.parse(
    file(set: set, pattern: pattern ?? 'UFR<>UBR UL<>UR', algs: [alg]),
  );
  final c = library.cases.single;
  expect(c.algs.length + c.broken.length, 1);
  return c.broken.firstOrNull?.problem;
}

void main() {
  test('reads a case with its source, main alg first', () {
    final library = AlgLibrary.parse(file(algs: [tPerm, 'U2 $tPerm']));
    final c = library.cases.single;
    expect(
      (c.id, c.set, c.name, c.group),
      ('the-case', AlgSet.pll, 'T', 'Adjacent'),
    );
    expect([for (final a in c.algs) a.text], [tPerm, 'U2 $tPerm']);
    expect(c.algs.first.moves, Algorithm.parse(tPerm));
    expect(c.algs.first.source.site, 'J Perm');
    expect(c.algs.first.source.url, 'https://jperm.net/pll');
    expect(library.broken, isEmpty);
  });

  group('every alg is run on the simulator while loading', () {
    test('a good alg passes, whichever way the top layer is turned', () {
      for (final u in ['', 'U ', 'U2 ', "U' "]) {
        expect(problemWith('$u$tPerm'), isNull);
        expect(
          problemWith("${u}R U R' U R U2 R'", set: 'oll', pattern: sunePicture),
          isNull,
        );
        expect(
          problemWith("${u}R U R'", set: 'f2l', pattern: easyPair),
          isNull,
        );
      }
    });

    test('a failing alg is kept out of the usable algs, with the reason', () {
      final library = AlgLibrary.parse(file(algs: ["R U R' U'", tPerm]));
      final c = library.cases.single;
      expect([for (final a in c.algs) a.text], [tPerm]);
      expect(c.broken.single.text, "R U R' U'");
      expect(c.broken.single.problem, 'Breaks F2L.');
      expect(library.broken.single, (c, c.broken.single));
    });

    test('text that is not an algorithm', () {
      expect(problemWith('R U Q'), "Can't be read: unknown move 'Q'.");
      expect(problemWith(''), 'Has no moves.');
    });

    test('PLL: must keep the top oriented and finish this exact case', () {
      expect(problemWith("R U R' U R U2 R'"), 'Twists the last layer.');
      expect(problemWith("M2 U M U2 M' U M2"), 'Solves a different case.');
      expect(problemWith("$tPerm D"), 'Breaks F2L.');
    });

    test('OLL: must keep F2L and orient this exact pattern', () {
      String? oll(String alg) =>
          problemWith(alg, set: 'oll', pattern: sunePicture);
      expect(oll("R U R'"), 'Breaks F2L.');
      // This one does orient the whole top, but leaves the bottom turned.
      expect(oll("R U R' U R U2 R' D"), 'Breaks F2L.');
      expect(oll("R U2 R' U' R U' R'"), 'Solves a different case.');
    });

    test('F2L: must solve the front-right pair and nothing else', () {
      String? f2l(String alg) =>
          problemWith(alg, set: 'f2l', pattern: easyPair);
      expect(f2l("R U' R'"), 'Solves a different case.');
      expect(f2l("F' U F"), 'Solves a different case.');
      expect(f2l("L U L'"), 'Works on the back-left slot, not front-right.');
      expect(
        f2l("R U R' L' U L"),
        'Works on the front-left and front-right slots, not front-right.',
      );
      expect(f2l("R U R' D"), 'Breaks the cross.');
      expect(f2l('U'), 'Solves a different case.');
    });
  });

  group('an alg marked broken in the file', () {
    Object marked(String text) => {
      'text': text,
      'source': 'page',
      'broken': 'Misprint on the page.',
    };

    test('is never offered, and shows the reason from the file', () {
      final c = AlgLibrary.parse(file(algs: [marked("R U R' U'"), tPerm]))
          .cases
          .single;
      expect([for (final a in c.algs) a.text], [tPerm]);
      expect(c.broken.single.reason, 'Misprint on the page.');
      expect(c.broken.single.problem, 'Breaks F2L.');
    });

    test('is still not offered if the simulator finds nothing wrong', () {
      final c = AlgLibrary.parse(file(algs: [marked(tPerm)])).cases.single;
      expect(c.algs, isEmpty);
      expect(c.broken.single.problem, isNull);
      expect(c.broken.single.reason, 'Misprint on the page.');
    });
  });

  group('a damaged file is refused, and says where', () {
    void refuses(String json, Object message) => expect(
      () => AlgLibrary.parse(json),
      throwsA(
        isA<FormatException>().having((e) => e.message, 'message', message),
      ),
    );

    test('unknown source, set or pattern', () {
      refuses(
        file(
          algs: [
            {'text': tPerm, 'source': 'nowhere'},
          ],
        ),
        'the-case: unknown source "nowhere"',
      );
      refuses(file(set: 'zbll'), 'the-case: unknown set "zbll"');
      refuses(file(pattern: 'UFR<>'), startsWith('the-case: '));
    });

    test('not the right kind of file', () {
      expect(() => AlgLibrary.parse('hello'), throwsFormatException);
      expect(() => AlgLibrary.parse('[]'), throwsFormatException);
      expect(() => AlgLibrary.parse('{"cases": 3}'), throwsFormatException);
    });
  });
}
