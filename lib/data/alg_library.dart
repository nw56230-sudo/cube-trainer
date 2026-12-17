import 'dart:convert';

import '../core/cube/cube.dart';
import 'alg_check.dart';

/// The page an algorithm was copied from.
class AlgSource {
  const AlgSource({
    required this.site,
    required this.title,
    required this.url,
    this.linkedFrom,
  });

  final String site;
  final String title;
  final String url;

  /// The page on [site] that links to [url], when the file is hosted elsewhere.
  final String? linkedFrom;
}

/// For algs typed in by the user.
const yourOwn = AlgSource(site: 'You', title: 'Your own alg', url: '');

/// One way to solve a case.
class CaseAlg {
  const CaseAlg({
    required this.text,
    required this.moves,
    required this.source,
    this.problem,
    this.markedBroken,
  });

  /// Exactly as printed on the source page, brackets included.
  final String text;

  /// Empty when [text] can't be read.
  final Algorithm moves;

  final AlgSource source;

  /// What the simulator found wrong, or null.
  final String? problem;

  /// Why the data file says not to use it, or null.
  final String? markedBroken;

  bool get isOwn => source == yourOwn;

  bool get isBroken => problem != null || markedBroken != null;

  /// Why it is broken, in plain words.
  String? get reason => markedBroken ?? problem;
}

class AlgCase {
  const AlgCase({
    required this.id,
    required this.set,
    required this.name,
    this.nickname,
    required this.group,
    required this.pattern,
    required this.algs,
    required this.broken,
  });

  /// Saved progress refers to this, so it must never change.
  final String id;

  final AlgSet set;
  final String name;

  /// What J Perm calls it in 2-look OLL, such as "Sune" for OLL 27.
  final String? nickname;

  final String group;

  /// The name with enough around it to stand on its own: "T perm",
  /// "OLL 27 (Sune)".
  String get title => set == AlgSet.pll
      ? '$name perm'
      : nickname == null
      ? name
      : '$name ($nickname)';

  /// A cube showing the case, drawn from a picture and not from [algs].
  final CubeState pattern;

  /// The algs that passed every check, main alg first.
  final List<CaseAlg> algs;

  /// The algs that must not be used.
  final List<CaseAlg> broken;
}

/// Every case the app teaches, read from `assets/algs.json`.
///
/// Reading the file runs each alg on the simulator, so a wrong alg can never
/// reach a lesson or a drill: it ends up in [broken] instead.
class AlgLibrary {
  const AlgLibrary({required this.sources, required this.cases});

  /// Throws [FormatException], naming the case, if the file is damaged.
  factory AlgLibrary.parse(String json) {
    if (jsonDecode(json) case {
      'sources': final Map<String, dynamic> sourcesJson,
      'cases': final List<dynamic> casesJson,
    }) {
      final sources = sourcesJson.map((id, s) => MapEntry(id, _source(id, s)));
      return AlgLibrary(
        sources: List.unmodifiable(sources.values),
        cases: List.unmodifiable([
          for (final c in casesJson) _case(c, sources),
        ]),
      );
    }
    throw const FormatException('Not an algorithm file');
  }

  final List<AlgSource> sources;
  final List<AlgCase> cases;

  List<(AlgCase, CaseAlg)> get broken => [
    for (final c in cases)
      for (final a in c.broken) (c, a),
  ];
}

AlgSource _source(String id, Object? json) => switch (json) {
  {
    'site': final String site,
    'title': final String title,
    'url': final String url,
  } =>
    AlgSource(
      site: site,
      title: title,
      url: url,
      linkedFrom: json['linkedFrom'] as String?,
    ),
  _ => throw FormatException('Bad source "$id"'),
};

AlgCase _case(Object? json, Map<String, AlgSource> sources) {
  if (json case {
    'id': final String id,
    'set': final String setName,
    'name': final String name,
    'group': final String group,
    'pattern': final Object picture,
    'algs': final List<dynamic> algsJson,
  }) {
    try {
      final set =
          AlgSet.values.asNameMap()[setName] ??
          (throw FormatException('unknown set "$setName"'));
      final pattern = _pattern(set, picture);
      final algs = [for (final a in algsJson) _alg(a, set, pattern, sources)];
      return AlgCase(
        id: id,
        set: set,
        name: name,
        nickname: json['nickname'] as String?,
        group: group,
        pattern: pattern,
        algs: List.unmodifiable(algs.where((a) => !a.isBroken)),
        broken: List.unmodifiable(algs.where((a) => a.isBroken)),
      );
    } on FormatException catch (e) {
      throw FormatException('$id: ${e.message}');
    }
  }
  throw FormatException('Bad case $json');
}

CubeState _pattern(AlgSet set, Object picture) => switch ((set, picture)) {
  (AlgSet.pll || AlgSet.pllCorners, final String arrows) => pllCube(arrows),
  (AlgSet.ollEdges, final String good) => ollEdgesCube(good),
  (AlgSet.oll, final List<dynamic> rows) => ollCube([
    for (final row in rows) '$row',
  ]),
  (
    AlgSet.f2l,
    {
      'corner': final String corner,
      'whiteFaces': final String whiteFaces,
      'edge': final String edge,
      'frontFaces': final String frontFaces,
    },
  ) =>
    f2lCube(
      corner: corner,
      whiteFaces: whiteFaces,
      edge: edge,
      frontFaces: frontFaces,
    ),
  _ => throw FormatException('bad pattern $picture'),
};

CaseAlg _alg(
  Object? json,
  AlgSet set,
  CubeState pattern,
  Map<String, AlgSource> sources,
) {
  if (json case {'text': final String text, 'source': final String sourceId}) {
    final source =
        sources[sourceId] ??
        (throw FormatException('unknown source "$sourceId"'));
    final (moves, problem) = readAlg(text, set, pattern);
    return CaseAlg(
      text: text,
      moves: moves,
      source: source,
      problem: problem,
      markedBroken: json['broken'] as String?,
    );
  }
  throw FormatException('bad alg $json');
}
