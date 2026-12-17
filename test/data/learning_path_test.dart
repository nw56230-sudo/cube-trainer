import 'dart:io';

import 'package:cube_trainer/core/cube/cube.dart';
import 'package:cube_trainer/data/alg_library.dart';
import 'package:cube_trainer/data/learning_path.dart';
import 'package:flutter_test/flutter_test.dart';

final library = AlgLibrary.parse(File('assets/algs.json').readAsStringSync());
final path = learningPath(library);

List<String> names(LearningStep step) => [for (final c in step.cases) c.name];

void main() {
  test('the steps come in the order of the plan', () {
    expect(
      [for (final step in path) step.title],
      ['2-look OLL and PLL', 'Full PLL', 'F2L', 'Full OLL'],
    );
  });

  test('each full set has all its cases, once', () {
    for (final (step, set) in [
      (path[1], AlgSet.pll),
      (path[2], AlgSet.f2l),
      (path[3], AlgSet.oll),
    ]) {
      final all = {for (final c in library.cases.where((c) => c.set == set)) c};
      expect(step.cases.toSet(), all);
      expect(step.cases, hasLength(all.length));
    }
  });

  test('no case is left out of the path', () {
    expect({for (final step in path) ...step.cases}, library.cases.toSet());
  });

  test('PLL starts with the easy wins: U, A, H, Z, T and J', () {
    expect(names(path[1]).take(9), [
      'Ua', 'Ub', 'Aa', 'Ab', 'H', 'Z', 'T', 'Ja', 'Jb', //
    ]);
  });

  test('2-look is 10 OLL and 6 PLL algs, shared with the full sets', () {
    final [cross, corners, place, edges] = path[0].groups;
    expect(names(path[0]), hasLength(16));
    expect([for (final c in cross.cases) c.set], everyElement(AlgSet.ollEdges));
    expect([
      for (final c in corners.cases) c.nickname,
    ], unorderedEquals(['Sune', 'Antisune', 'H', 'Pi', 'U', 'T', 'L']));
    expect([
      for (final c in place.cases) c.set,
    ], everyElement(AlgSet.pllCorners));
    expect([for (final c in edges.cases) c.name], ['Ua', 'Ub', 'H', 'Z']);
    expect(path[1].cases, containsAll(edges.cases));
    expect(path[3].cases, containsAll(corners.cases));
  });

  test('OLL is grouped by shape', () {
    for (final group in path[3].groups) {
      expect({for (final c in group.cases) c.group}, {group.title});
    }
  });
}
