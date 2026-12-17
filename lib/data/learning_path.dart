import '../core/cube/cube.dart';
import 'alg_library.dart';

/// Cases that belong together, such as the OLL cases with a dot.
class CaseGroup {
  const CaseGroup(this.title, this.cases);

  final String title;
  final List<AlgCase> cases;
}

class LearningStep {
  const LearningStep(
    this.title,
    this.about,
    this.groups, {
    this.habits = const [],
  });

  final String title;

  /// What this step is good for, in one line.
  final String about;

  final List<CaseGroup> groups;

  /// Short advice that algs alone don't teach.
  final List<String> habits;

  List<AlgCase> get cases => [for (final g in groups) ...g.cases];
}

/// Everything to learn, in the order to learn it. The steps share cases: Sune
/// learned for 2-look OLL is also learned in full OLL.
List<LearningStep> learningPath(AlgLibrary library) {
  List<AlgCase> byId(String set, String names) => [
    for (final name in names.toLowerCase().split(' '))
      ...library.cases.where((c) => c.id == '$set-$name'),
  ];
  List<AlgCase> pll(String names) => byId('pll', names);
  List<AlgCase> oll(String numbers) => byId('oll', numbers);
  List<AlgCase> ofSet(AlgSet set) => [
    ...library.cases.where((c) => c.set == set),
  ];
  List<CaseGroup> grouped(AlgSet set, Iterable<String> titles) => [
    for (final title in titles)
      CaseGroup(title, [...ofSet(set).where((c) => c.group == title)]),
  ];
  return [
    LearningStep(
      '2-look OLL and PLL',
      'Solve the last layer in four short steps with 16 algs.',
      [
        CaseGroup('OLL: make the cross', ofSet(AlgSet.ollEdges)),
        CaseGroup('OLL: turn the corners', oll('27 26 21 22 23 24 25')),
        CaseGroup('PLL: place the corners', ofSet(AlgSet.pllCorners)),
        CaseGroup('PLL: place the edges', pll('Ua Ub H Z')),
      ],
    ),
    LearningStep(
      'Full PLL',
      'Place the whole last layer with one alg instead of two.',
      [
        CaseGroup('Easy wins', pll('Ua Ub Aa Ab H Z T Ja Jb')),
        CaseGroup('Adjacent corners', pll('F Ra Rb Ga Gb Gc Gd')),
        CaseGroup('Diagonal corners', pll('Y V E Na Nb')),
      ],
    ),
    LearningStep(
      'F2L',
      'Solve each corner and edge pair in one go.',
      grouped(AlgSet.f2l, {for (final c in ofSet(AlgSet.f2l)) c.group}),
      habits: const [
        'Find your first pair before you start the cross, if you can.',
        'While your hands solve one pair, look for the next one.',
        'Turn a little slower if that means you never have to stop.',
        'Fill the back slots first: the front ones are easier to see.',
        'Avoid turning the whole cube. Try the other hand or a back slot.',
      ],
    ),
    LearningStep(
      'Full OLL',
      'Make the whole top yellow with one alg instead of two.',
      // Shapes you half know from 2-look first, the dots last.
      grouped(AlgSet.oll, const [
        'Cross',
        'T Shape',
        'C Shape',
        'P Shape',
        'Square Shape',
        'W Shape',
        'Corners Oriented',
        'I Shape',
        'Small L Shape',
        'Small Lightning Bolt',
        'Big Lightning Bolt',
        'Fish Shape',
        'Knight Move Shape',
        'Awkward Shape',
        'Dot',
      ]),
    ),
  ];
}
