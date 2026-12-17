import 'package:cube_trainer/core/cube/cube.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Algorithm.parse', () {
    test('basic moves, primes and doubles', () {
      expect(Algorithm.parse("R U R' U2").toString(), "R U R' U2");
    });

    test('tolerates whitespace, parentheses and brackets', () {
      expect(Algorithm.parse("  (R   U\nR')\t[U2] ").toString(), "R U R' U2");
    });

    test('accepts curly primes and Rw style wide moves', () {
      expect(Algorithm.parse('R’ Rw Uw2 Fw′').toString(), "R' r u2 f'");
    });

    test("2' equals 2, and R3 equals R'", () {
      expect(Algorithm.parse("R2' U3").toString(), "R2 U'");
      expect(Algorithm.parse("R3'").toString(), 'R');
    });

    test('moves written without spaces', () {
      expect(Algorithm.parse("RUR'U'").toString(), "R U R' U'");
    });

    test('slices, rotations, lowercase wide', () {
      expect(Algorithm.parse("M' E S x y z r l u d f b").length, 12);
    });

    test('rejects bad input with a position', () {
      expect(() => Algorithm.parse('R Q'), throwsFormatException);
      expect(() => Algorithm.parse("R'2"), throwsFormatException);
      expect(() => Algorithm.parse('R4'), throwsFormatException);
      expect(Algorithm.tryParse('hello'), isNull);
      try {
        Algorithm.parse('R U Q');
      } on FormatException catch (e) {
        expect(e.offset, 4);
      }
    });

    test('a number after a bracketed group repeats the group', () {
      expect(
        Algorithm.parse("(U R U' R')3").toString(),
        "U R U' R' U R U' R' U R U' R'",
      );
      expect(Algorithm.parse("F (R U)2 F'").toString(), "F R U R U F'");
      expect(Algorithm.parse('((R U)2 F)2').toString(), 'R U R U F R U R U F');
    });

    test(
      'a repeat count needs a group, and errors still point at the text',
      () {
        expect(() => Algorithm.parse('R U)2'), throwsFormatException);
        try {
          Algorithm.parse('(R U)2 Q');
          fail('should not parse');
        } on FormatException catch (e) {
          expect(e.offset, 7);
        }
      },
    );

    test('empty text is the empty algorithm', () {
      expect(Algorithm.parse('  ').isEmpty, isTrue);
    });
  });

  group('inverse', () {
    test('reverses order and flips each turn', () {
      expect(
        Algorithm.parse("R U R' U2 F").inverse.toString(),
        "F' U2 R U' R'",
      );
    });

    test('inverse of inverse is the original', () {
      final a = Algorithm.parse("r U R' U' M' U R U' R' f2");
      expect(a.inverse.inverse, a);
    });
  });
}
