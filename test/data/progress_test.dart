import 'dart:convert';
import 'dart:io';

import 'package:cube_trainer/data/alg_library.dart';
import 'package:cube_trainer/data/progress.dart';
import 'package:flutter_test/flutter_test.dart';

final library = AlgLibrary.parse(File('assets/algs.json').readAsStringSync());

AlgCase byId(String id) => library.cases.singleWhere((c) => c.id == id);

void main() {
  late Directory folder;
  late File file;
  setUp(() {
    folder = Directory.systemTemp.createTempSync('cube_trainer_test');
    file = File('${folder.path}/progress.json');
  });
  tearDown(() => folder.deleteSync(recursive: true));

  Future<Progress> reopened(Progress progress) async {
    await progress.saved;
    return Progress.open(file);
  }

  group('status', () {
    test('starts as New and is still there after a restart', () async {
      final progress = await Progress.open(file);
      expect(progress.statusOf('pll-t'), CaseStatus.fresh);
      progress.setStatus(['pll-t'], CaseStatus.learning);
      progress.setStatus(['pll-ua', 'pll-ub'], CaseStatus.learned);
      final again = await reopened(progress);
      expect(again.problem, isNull);
      expect(again.statusOf('pll-t'), CaseStatus.learning);
      expect(again.statusOf('pll-ua'), CaseStatus.learned);
      expect(again.statusOf('pll-ub'), CaseStatus.learned);
      expect(again.statusOf('pll-z'), CaseStatus.fresh);
    });

    test('many quick changes in a row all end up in the file', () async {
      final progress = await Progress.open(file);
      for (final c in library.cases) {
        progress.setStatus([c.id], CaseStatus.learned);
      }
      final again = await reopened(progress);
      for (final c in library.cases) {
        expect(again.statusOf(c.id), CaseStatus.learned);
      }
    });

    test('a change to many cases can be undone', () async {
      final progress = await Progress.open(file);
      progress.setStatus(['pll-t'], CaseStatus.learning);
      final before = progress.setStatus([
        'pll-t',
        'pll-ua',
      ], CaseStatus.learned);
      progress.restore(before);
      expect(progress.statusOf('pll-t'), CaseStatus.learning);
      expect(progress.statusOf('pll-ua'), CaseStatus.fresh);
      final again = await reopened(progress);
      expect(again.statusOf('pll-t'), CaseStatus.learning);
    });

    test('listeners hear about it, but not when nothing changes', () async {
      final progress = await Progress.open(file);
      var heard = 0;
      progress.addListener(() => heard++);
      progress.setStatus(['pll-t'], CaseStatus.learned);
      expect(heard, 1);
      progress.setStatus(['pll-t'], CaseStatus.learned);
      expect(heard, 1);
    });

    test(
      'every change has its time, for merging two computers later',
      () async {
        final progress = await Progress.open(file);
        progress.setStatus(['pll-t'], CaseStatus.learned);
        await progress.saved;
        final json = jsonDecode(file.readAsStringSync()) as Map;
        expect(json['version'], 1);
        final changed = DateTime.parse(json['cases']['pll-t']['changed']);
        expect(changed.isUtc, isTrue);
        expect(DateTime.now().difference(changed).inMinutes, 0);
      },
    );
  });

  group('your own algs', () {
    const mine = "U R U R' U' R' F R2 U' R' U' R U R' F'";

    test('the main alg is used until you pick another', () async {
      final progress = await Progress.open(file);
      final c = byId('pll-ua');
      expect(progress.algOf(c), c.algs.first);
      progress.choose(c, c.algs[1]);
      expect(progress.algOf(c), c.algs[1]);
      expect((await reopened(progress)).algOf(c)!.text, c.algs[1].text);
    });

    test('an added alg is offered next to the others and used', () async {
      final progress = await Progress.open(file);
      final c = byId('pll-t');
      expect(progress.addAlg(c, '  $mine '), isNull);
      final again = await reopened(progress);
      expect(again.algsOf(c), hasLength(c.algs.length + 1));
      expect(again.algsOf(c).last.text, mine);
      expect(again.algsOf(c).last.isOwn, isTrue);
      expect(again.algOf(c)!.text, mine);
      expect(again.algsOf(byId('pll-ua')), hasLength(3));
    });

    test('a wrong alg is refused, and it says why', () async {
      final progress = await Progress.open(file);
      final c = byId('pll-t');
      expect(
        progress.addAlg(c, "R U R' U'"),
        "This alg doesn't solve T perm: it breaks F2L.",
      );
      expect(
        progress.addAlg(c, c.algs.first.text.replaceFirst('F ', 'F2 ')),
        isNotNull,
      );
      expect(progress.addAlg(c, 'hello'), startsWith("Can't be read"));
      expect(progress.addAlg(c, '  '), 'Has no moves.');
      expect(progress.algsOf(c), hasLength(1));
      expect(progress.algOf(c), c.algs.first);
    });

    test('the same moves twice are refused, whatever the brackets', () async {
      final progress = await Progress.open(file);
      final c = byId('pll-ua');
      expect(
        progress.addAlg(c, c.algs.first.text.replaceFirst('M2 U', '(M2 U)')),
        'You already have this alg.',
      );
    });

    test('deleting the alg you use goes back to the main alg', () async {
      final progress = await Progress.open(file);
      final c = byId('pll-t');
      progress.addAlg(c, 'U2 $mine');
      final before = progress.deleteAlg(c, progress.algOf(c)!);
      expect(progress.algsOf(c), c.algs);
      expect(progress.algOf(c), c.algs.first);
      progress.restore(before);
      expect(progress.algOf(c)!.text, 'U2 $mine');
    });

    test('changing your own alg replaces it', () async {
      final progress = await Progress.open(file);
      final c = byId('pll-t');
      progress.addAlg(c, 'U2 $mine');
      final problem = progress.addAlg(
        c,
        'U $mine',
        insteadOf: progress.algOf(c),
      );
      expect(problem, isNull);
      expect(progress.algsOf(c), hasLength(2));
      expect(progress.algOf(c)!.text, 'U $mine');
    });

    test('a saved alg that is wrong is shown as broken, not used', () async {
      file.writeAsStringSync(
        jsonEncode({
          'version': 1,
          'cases': {
            'pll-t': {
              'status': 'learned',
              'alg': "R U R' U'",
              'own': ["R U R' U'"],
              'changed': '2026-12-17T10:00:00.000Z',
            },
          },
        }),
      );
      final progress = await Progress.open(file);
      final c = byId('pll-t');
      expect(progress.statusOf('pll-t'), CaseStatus.learned);
      expect(progress.algOf(c), c.algs.first);
      expect(progress.algsOf(c).last.reason, 'Breaks F2L.');
    });
  });

  test('a case without a working alg has a picture, but no alg', () {
    final t = byId('pll-t');
    final c = AlgCase(
      id: t.id,
      set: t.set,
      name: t.name,
      group: t.group,
      pattern: t.pattern,
      algs: const [],
      broken: t.algs,
    );
    final progress = Progress();
    expect(progress.algOf(c), isNull);
    expect(progress.pictureOf(c), t.pattern);
    progress.addAlg(c, "U R U R' U' R' F R2 U' R' U' R U R' F'");
    expect(progress.algOf(c)!.isOwn, isTrue);
    progress.deleteAlg(c, progress.algOf(c)!);
    expect(progress.algOf(c), isNull);
  });

  group('when something is wrong with the file', () {
    test('a damaged file is kept aside, not overwritten', () async {
      for (final text in ['{"version": 1, "cases": {"pll', '[]', '']) {
        file.writeAsStringSync(text);
        final progress = await Progress.open(file);
        expect(progress.problem, contains('damaged'));
        progress.setStatus(['pll-t'], CaseStatus.learned);
        expect(
          (await reopened(progress)).statusOf('pll-t'),
          CaseStatus.learned,
        );
        final kept = folder.listSync().whereType<File>().singleWhere(
          (f) => f.path.contains('damaged'),
        );
        expect(kept.readAsStringSync(), text);
        kept.deleteSync();
      }
    });

    test('a file from a newer app is left alone', () async {
      const text = '{"version": 2, "cases": {}}';
      file.writeAsStringSync(text);
      final progress = await Progress.open(file);
      expect(progress.problem, contains('newer version'));
      progress.setStatus(['pll-t'], CaseStatus.learned);
      await progress.saved;
      expect(file.readAsStringSync(), text);
      expect(progress.problem, contains('newer version'));
    });

    test('it says so when saving fails, and when it works again', () async {
      final progress = await Progress.open(
        File('${folder.path}/missing/progress.json'),
      );
      progress.setStatus(['pll-t'], CaseStatus.learned);
      await progress.saved;
      expect(progress.problem, contains("can't be saved"));
      Directory('${folder.path}/missing').createSync();
      progress.setStatus(['pll-ua'], CaseStatus.learned);
      await progress.saved;
      expect(progress.problem, isNull);
    });

    test('no half-written file is left behind', () async {
      final progress = await Progress.open(file);
      progress.setStatus(['pll-t'], CaseStatus.learned);
      await progress.saved;
      expect([for (final f in folder.listSync()) f.path], [file.path]);
    });
  });

  test('nothing is written to disk without a file', () async {
    final progress = Progress();
    progress.setStatus(['pll-t'], CaseStatus.learned);
    await progress.saved;
    expect(progress.problem, isNull);
    expect(progress.statusOf('pll-t'), CaseStatus.learned);
  });
}
