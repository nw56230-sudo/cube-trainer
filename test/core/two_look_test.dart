import 'package:cube_trainer/core/cube/cube.dart';
import 'package:flutter_test/flutter_test.dart';

const sune = "R U R' U R U2 R'";
const tPerm = "R U R' U' R' F R2 U' R' U' R U R' F'";
const yPerm = "F R U' R' U' R U R' F' R U R' U' R' F R F'";
const uPerm = "M2 U M U2 M' U M2";

CubeState after(String alg) => CubeState.solved().applyText(alg);

void main() {
  group('2-look OLL, first look: only the top edges count', () {
    test('a picture says which edges already show the top colour', () {
      expect(ollEdgesCube('UL UR').sticker(Face.u, 1, 0), Face.u.index);
      expect(ollEdgesCube('UL UR').sticker(Face.u, 1, 2), Face.u.index);
      expect(ollEdgesCube('UL UR').sticker(Face.u, 0, 1), isNot(Face.u.index));
      expect(ollEdgesCube('UL UR').sticker(Face.b, 0, 1), Face.u.index);
      expect(ollEdgesCube('').sticker(Face.u, 1, 0), isNot(Face.u.index));
    });

    test('an impossible or unreadable picture is refused', () {
      expect(() => ollEdgesCube('UL'), throwsFormatException);
      expect(() => ollEdgesCube('UL UX'), throwsFormatException);
      expect(() => ollEdgesCube('UL UL'), throwsFormatException);
    });

    test('done means a top cross, with F2L intact', () {
      expect(isDone(AlgSet.ollEdges, after(sune)), isTrue);
      expect(isDone(AlgSet.ollEdges, after("F R U R' U' F'")), isFalse);
      expect(isDone(AlgSet.ollEdges, after("R U R'")), isFalse);
    });

    test('the corners make no difference, the edges do', () {
      String key(CubeState c) => caseKey(AlgSet.ollEdges, c);
      final line = ollEdgesCube('UL UR');
      expect(key(ollEdgesCube('UB UF')), key(line));
      // OLL 45 and OLL 56 share the line but have different corners.
      for (final picture in [
        ['..Y..', 'Y..Y.', '.YYY.', 'Y..Y.', '..Y..'],
        ['..Y..', 'Y...Y', '.YYY.', 'Y...Y', '..Y..'],
      ]) {
        expect(key(ollCube(picture)), key(line));
      }
      expect(key(line), isNot(key(ollEdgesCube('UL UB'))));
      expect(key(line), isNot(key(ollEdgesCube(''))));
    });
  });

  group('2-look PLL, first look: only the top corners count', () {
    test('done means the corners fit, whatever the edges do', () {
      expect(isDone(AlgSet.pllCorners, after(uPerm)), isTrue);
      expect(isDone(AlgSet.pllCorners, after("$uPerm U'")), isTrue);
      expect(isDone(AlgSet.pllCorners, after(tPerm)), isFalse);
      expect(isDone(AlgSet.pllCorners, after(yPerm)), isFalse);
      expect(isDone(AlgSet.pllCorners, after(sune)), isFalse);
      expect(isDone(AlgSet.pllCorners, after("R U R'")), isFalse);
    });

    test('the edges make no difference, the corners do', () {
      String key(CubeState c) => caseKey(AlgSet.pllCorners, c);
      final t = CubeState.solvedBy(Algorithm.parse(tPerm));
      final y = CubeState.solvedBy(Algorithm.parse(yPerm));
      expect(key(t), key(pllCube('UFR<>UBR')));
      expect(key(t.applyText(uPerm)), key(t));
      expect(key(t.applyText('U')), key(t));
      expect(key(y), key(pllCube('UBL<>UFR')));
      expect(key(y), isNot(key(t)));
    });
  });
}
