import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../core/cube/cube.dart';
import 'alg_check.dart';
import 'alg_library.dart';

/// How well a case is known.
enum CaseStatus {
  fresh('new', 'New'),
  learning('learning', 'Learning'),
  learned('learned', 'Learned');

  const CaseStatus(this.id, this.label);

  /// Its name in progress.json.
  final String id;
  final String label;
}

/// What is saved about one case.
@immutable
class CaseProgress {
  const CaseProgress({
    this.status = CaseStatus.fresh,
    this.alg,
    this.own = const [],
  });

  final CaseStatus status;

  /// The text of the alg you picked, or null for the main one.
  final String? alg;

  /// The algs you added.
  final List<String> own;

  @override
  bool operator ==(Object other) =>
      other is CaseProgress &&
      other.status == status &&
      other.alg == alg &&
      listEquals(other.own, own);

  @override
  int get hashCode => Object.hash(status, alg, Object.hashAll(own));
}

/// Everything you have done in the app. Each change is saved right away.
class Progress extends ChangeNotifier {
  /// Progress that is only kept until the app closes, because of a problem.
  Progress([this._problem]) : _file = null;

  Progress._(this._file, [this._problem]);

  /// Reads [file], which does not have to exist yet. Never throws: if
  /// something is wrong, [problem] says what.
  static Future<Progress> open(File file) async {
    final String text;
    try {
      if (!await file.exists()) return Progress._(file);
      text = utf8.decode(await file.readAsBytes(), allowMalformed: true);
    } on FileSystemException catch (e) {
      return Progress(
        "Your progress can't be read, so changes are not saved: ${_why(e)}.",
      );
    }
    try {
      return Progress._(file).._read(jsonDecode(text));
    } on _NewerVersion {
      return Progress(
        'Your progress was saved by a newer version of this app, so changes '
        'are not saved. Please update the app.',
      );
    } on FormatException {
      final stamp = DateTime.now().millisecondsSinceEpoch;
      final aside = '${file.path}.damaged-$stamp';
      try {
        await file.rename(aside);
      } on FileSystemException {
        return Progress(
          'Your progress file is damaged, so changes are not saved: '
          '${file.path}',
        );
      }
      return Progress._(
        file,
        'Your progress file was damaged, so the app started a new one. The '
        'damaged file is kept here: $aside',
      );
    }
  }

  final File? _file;
  final _cases = <String, CaseProgress>{};
  final _changed = <String, DateTime>{};

  /// What is wrong with loading or saving, in plain words, or null.
  String? get problem => _problem;
  String? _problem;

  CaseProgress _of(String id) => _cases[id] ?? const CaseProgress();

  CaseStatus statusOf(String id) => _of(id).status;

  /// Returns how the cases were before, for [restore].
  Map<String, CaseProgress> setStatus(
    Iterable<String> ids,
    CaseStatus status,
  ) => _update({
    for (final id in ids)
      id: CaseProgress(status: status, alg: _of(id).alg, own: _of(id).own),
  });

  /// Undoes a change.
  void restore(Map<String, CaseProgress> before) => _update(before);

  /// Every alg for [c]: the ones in the app, then your own. One of your own can
  /// be broken if the file was changed outside the app.
  List<CaseAlg> algsOf(AlgCase c) => [
    ...c.algs,
    for (final text in _of(c.id).own) _ownAlg(c, text),
  ];

  /// The alg you use for [c]. Null only if none of its algs work.
  CaseAlg? algOf(AlgCase c) {
    final usable = algsOf(c).where((a) => !a.isBroken);
    final picked = _of(c.id).alg;
    return usable.where((a) => a.text == picked).firstOrNull ??
        usable.firstOrNull;
  }

  /// [c] held the way the alg you use starts.
  CubeState pictureOf(AlgCase c) {
    final alg = algOf(c);
    return alg == null ? c.pattern : CubeState.solvedBy(alg.moves);
  }

  void choose(AlgCase c, CaseAlg alg) => _update({
    c.id: CaseProgress(
      status: statusOf(c.id),
      alg: alg == c.algs.firstOrNull ? null : alg.text,
      own: _of(c.id).own,
    ),
  });

  /// Why [text] can't be added to [c], in plain words, or null if it can.
  String? problemWithAlg(AlgCase c, String text, {CaseAlg? insteadOf}) {
    final alg = _ownAlg(c, text.trim());
    if (alg.isBroken) {
      final why = alg.reason!;
      if (alg.moves.isEmpty) return why;
      return "This alg doesn't solve ${c.title}: "
          'it ${why[0].toLowerCase()}${why.substring(1)}';
    }
    final known = algsOf(c).any((a) => a != insteadOf && a.moves == alg.moves);
    return known ? 'You already have this alg.' : null;
  }

  /// Adds your own alg and starts using it, in the place of [insteadOf] if that
  /// is one of your own. Returns why not if it does not solve the case.
  String? addAlg(AlgCase c, String text, {CaseAlg? insteadOf}) {
    final problem = problemWithAlg(c, text, insteadOf: insteadOf);
    if (problem != null) return problem;
    final own = [..._of(c.id).own], alg = text.trim();
    final old = own.indexOf(insteadOf?.text ?? '');
    old < 0 ? own.add(alg) : own[old] = alg;
    _update({c.id: CaseProgress(status: statusOf(c.id), alg: alg, own: own)});
    return null;
  }

  /// Deletes one of your own algs. Returns how it was before, for [restore].
  Map<String, CaseProgress> deleteAlg(AlgCase c, CaseAlg alg) {
    final old = _of(c.id);
    return _update({
      c.id: CaseProgress(
        status: old.status,
        alg: old.alg == alg.text ? null : old.alg,
        own: [...old.own.where((text) => text != alg.text)],
      ),
    });
  }

  CaseAlg _ownAlg(AlgCase c, String text) {
    final (moves, problem) = readAlg(text, c.set, c.pattern);
    return CaseAlg(text: text, moves: moves, source: yourOwn, problem: problem);
  }

  Map<String, CaseProgress> _update(Map<String, CaseProgress> changes) {
    final before = <String, CaseProgress>{};
    for (final MapEntry(key: id, value: now) in changes.entries) {
      if (now == _of(id)) continue;
      before[id] = _of(id);
      _cases[id] = now;
      _changed[id] = DateTime.now().toUtc();
    }
    if (before.isNotEmpty) {
      notifyListeners();
      _save();
    }
    return before;
  }

  // ---------------------------------------------------------------------
  // The file
  // ---------------------------------------------------------------------

  /// Done when every change so far is on disk (or [problem] says why not).
  Future<void> get saved async => _saving;
  Future<void>? _saving;
  bool _again = false;

  void _save() {
    if (_file == null) return;
    _again = true;
    _saving ??= _writeAll(_file).whenComplete(() => _saving = null);
  }

  /// One write at a time. Changes made meanwhile go into the next one.
  Future<void> _writeAll(File file) async {
    while (_again) {
      _again = false;
      String? problem;
      try {
        // Written next to it and then swapped in, so a crash or power cut can't
        // leave half a file.
        final next = File('${file.path}.new');
        await next.writeAsString(_write(), flush: true);
        await next.rename(file.path);
      } on FileSystemException catch (e) {
        problem = "Your progress can't be saved: ${_why(e)}.";
      }
      if (problem != _problem) {
        _problem = problem;
        notifyListeners();
      }
    }
  }

  static String _why(FileSystemException e) =>
      '${e.osError?.message ?? e.message} (${e.path})';

  String _write() => const JsonEncoder.withIndent(' ').convert({
    'version': 1,
    'cases': {
      for (final MapEntry(key: id, value: c) in _cases.entries)
        id: {
          'status': c.status.id,
          'alg': ?c.alg,
          if (c.own.isNotEmpty) 'own': c.own,
          'changed': _changed[id]!.toIso8601String(),
        },
    },
  });

  void _read(Object? json) {
    if (json case {'version': final int version} when version > 1) {
      throw _NewerVersion();
    }
    if (json case {'version': 1, 'cases': final Map<String, dynamic> cases}) {
      for (final MapEntry(key: id, value: c) in cases.entries) {
        if (c case {
          'status': final String status,
          'changed': final String changed,
        }) {
          _cases[id] = CaseProgress(
            status: CaseStatus.values.firstWhere(
              (s) => s.id == status,
              orElse: () => throw FormatException('Unknown status "$status"'),
            ),
            alg: c['alg'] is String ? c['alg'] as String : null,
            own: [...(c['own'] as List? ?? []).whereType<String>()],
          );
          _changed[id] = DateTime.parse(changed);
        } else {
          throw FormatException('Bad case "$id"');
        }
      }
      return;
    }
    throw const FormatException('Not a progress file');
  }
}

class _NewerVersion implements Exception {}
