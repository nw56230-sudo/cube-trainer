import 'move.dart';

/// A sequence of moves, parsed from and printed in standard notation.
class Algorithm {
  const Algorithm(this.moves);

  final List<Move> moves;

  static const empty = Algorithm([]);

  /// Parses standard notation such as `R U R' U2 (r U R' U') M x`.
  ///
  /// Accepts: whitespace of any kind, round and square brackets (grouping
  /// only), curly or backtick primes, `Rw` style wide moves, `2'`, `R3`, and
  /// `(R U R' U')3` for a group done three times.
  /// Throws [FormatException] pointing at the first bad character.
  factory Algorithm.parse(String text) {
    final src = text
        .replaceAll(RegExp('[’′`‘]'), "'")
        .replaceAll(RegExp(r'[\[\],]'), ' ');
    final token = RegExp(r"([RLUDFB]w|[RLUDFBMESxyzrludfb])([123]?)('?)");
    final repeat = RegExp(r'\)([1-9])');
    final moves = <Move>[];
    final groupStarts = <int>[];
    var i = 0;
    while (i < src.length) {
      if (src.codeUnitAt(i) <= 32) {
        i++;
        continue;
      }
      if (src[i] == '(') {
        groupStarts.add(moves.length);
        i++;
        continue;
      }
      if (src[i] == ')') {
        final start = groupStarts.isEmpty ? null : groupStarts.removeLast();
        final times = repeat.matchAsPrefix(src, i);
        if (times == null || start == null) {
          i++;
          continue;
        }
        final group = moves.sublist(start);
        for (var n = 1; n < int.parse(times.group(1)!); n++) {
          moves.addAll(group);
        }
        i = times.end;
        continue;
      }
      final m = token.matchAsPrefix(src, i);
      if (m == null) {
        throw FormatException(
          "Unknown move at position $i: '${src[i]}'",
          text,
          i,
        );
      }
      i = m.end;
      var sym = m.group(1)!;
      if (sym.length == 2) sym = sym[0].toLowerCase();
      final amount = m.group(2)!.isEmpty ? 1 : int.parse(m.group(2)!);
      final turns = m.group(3)!.isEmpty ? amount : (4 - amount) % 4;
      final kind = MoveKind.values.firstWhere((k) => k.symbol == sym);
      if (turns != 0) moves.add(Move(kind, turns));
    }
    return Algorithm(List.unmodifiable(moves));
  }

  /// Like [Algorithm.parse] but returns null instead of throwing.
  static Algorithm? tryParse(String text) {
    try {
      return Algorithm.parse(text);
    } on FormatException {
      return null;
    }
  }

  /// The algorithm that undoes this one.
  Algorithm get inverse =>
      Algorithm(List.unmodifiable(moves.reversed.map((m) => m.inverse)));

  Algorithm operator +(Algorithm other) =>
      Algorithm(List.unmodifiable([...moves, ...other.moves]));

  int get length => moves.length;
  bool get isEmpty => moves.isEmpty;

  /// True if any move turns the whole cube or a middle slice, so the cube
  /// can end up rotated relative to where it started.
  bool get movesCentres =>
      moves.any((m) => m.kind.minDepth != 1 || m.kind.maxDepth != 1);

  @override
  String toString() => moves.join(' ');

  @override
  bool operator ==(Object other) =>
      other is Algorithm &&
      other.moves.length == moves.length &&
      Iterable<int>.generate(moves.length)
          .every((i) => moves[i] == other.moves[i]);

  @override
  int get hashCode => Object.hashAll(moves);
}
