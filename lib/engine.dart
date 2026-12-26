/// Regole del gioco, generatore di livelli e risolutore.
/// Solo Dart puro: si può provare senza telefono.
library;

import 'dart:math' as math;

const int capacity = 4;

enum Difficulty { facile, medio, difficile, esperto, maestro }

extension DifficultyInfo on Difficulty {
  String get letter => FriendCode.letters[index];
}

typedef Move = (int, int);

bool isDone(List<int> t) =>
    t.length == capacity && t.every((c) => c == t.first);

/// Una posizione di gioco. Ogni vaso va dal fondo alla cima.
/// Il contenitore magico, se c'è, ha indice [magicIndex].
class Board {
  const Board(this.tubes, [this.magic, this.locks = const []]);

  factory Board.decode(String s) {
    List<int> read(String t) => t.split('').map(int.parse).toList();
    final whole = s.split('#');
    final parts = whole[0].split('*');
    return Board(
      parts[0].split('/').map((t) => t.isEmpty ? <int>[] : read(t)).toList(),
      parts.length < 2 ? null : (parts[1].isEmpty ? <int>[] : read(parts[1])),
      whole.length < 2 ? const [] : read(whole[1]),
    );
  }

  final List<List<int>> tubes;
  final List<int>? magic;

  /// Vasi con il lucchetto: si aprono dopo tanti colori completati.
  final List<int> locks;

  int get doneCount => tubes.where(isDone).length;
  int lockOf(int i) => i < locks.length && i < tubes.length ? locks[i] : 0;
  bool isLocked(int i) => lockOf(i) > doneCount;

  int get magicIndex => tubes.length;
  int get count => tubes.length + (magic == null ? 0 : 1);
  List<int> at(int i) => i == magicIndex ? magic! : tubes[i];
  bool isMagic(int i) => magic != null && i == magicIndex;

  bool get solved =>
      (magic?.isEmpty ?? true) && tubes.every((t) => t.isEmpty || isDone(t));

  Board withMagic() => Board(tubes, <int>[], locks);
  Board withTube() => Board([...tubes, <int>[]], magic, locks);

  String encode() =>
      tubes.map((t) => t.join()).join('/') +
      (magic == null ? '' : '*${magic!.join()}') +
      (locks.isEmpty ? '' : '#${locks.join()}');

  /// Uguale per posizioni che differiscono solo nell'ordine dei vasi.
  String get key {
    final k = [
      for (var i = 0; i < tubes.length; i++)
        (isLocked(i) ? 'L${locks[i]}' : '') + tubes[i].join(),
    ]..sort();
    return k.join('/') + (magic == null ? '' : '*${magic!.join()}');
  }

  bool canTake(int i) {
    final t = at(i);
    return t.isNotEmpty && !isLocked(i) && (isMagic(i) || !isDone(t));
  }

  /// Versa da [from] a [to]. Restituisce null se la mossa non è valida.
  /// Nel magico entra qualsiasi colore; quando si svuota, sparisce.
  Board? pour(int from, int to) {
    if (from == to || !canTake(from) || isLocked(to)) return null;
    final s = at(from), d = at(to);
    if (d.length >= capacity) return null;
    final color = s.last;
    if (d.isNotEmpty && !isMagic(to) && d.last != color) return null;
    var n = 0;
    while (n < s.length &&
        s[s.length - 1 - n] == color &&
        d.length + n < capacity) {
      n++;
    }
    final newS = s.sublist(0, s.length - n);
    final newD = [...d, for (var i = 0; i < n; i++) color];
    List<int> pick(int i, List<int> old) =>
        i == from ? newS : (i == to ? newD : old);
    var m = magic == null ? null : pick(magicIndex, magic!);
    if (isMagic(from) && newS.isEmpty) m = null;
    return Board(
      [for (var i = 0; i < tubes.length; i++) pick(i, tubes[i])],
      m,
      locks,
    );
  }
}

class Solution {
  const Solution.found(List<Move> this.moves) : known = true;
  const Solution.dead() : moves = null, known = true;
  const Solution.unknown() : moves = null, known = false;

  final List<Move>? moves;
  final bool known;
  bool get isDead => known && moves == null;
}

class _Node {
  _Node(this.board, this.parent, this.move);
  final Board board;
  final _Node? parent;
  final Move? move;
}

/// Ricerca in profondità. Oltre [limit] posizioni si arrende (unknown).
/// Con [shuffle] prova strade diverse, per cercarne una più corta.
Solution solve(Board start, {int limit = 30000, SeededRandom? shuffle}) {
  final seen = <String>{start.key};
  final stack = <_Node>[_Node(start, null, null)];
  while (stack.isNotEmpty) {
    final node = stack.removeLast();
    final b = node.board;
    if (b.solved) {
      final path = <Move>[];
      for (_Node? n = node; n?.move != null; n = n.parent) {
        path.add(n!.move!);
      }
      return Solution.found(path.reversed.toList());
    }
    if (seen.length > limit) return const Solution.unknown();
    final toMagic = <_Node>[], toEmpty = <_Node>[], toColor = <_Node>[];
    for (var i = 0; i < b.count; i++) {
      if (!b.canTake(i)) continue;
      final s = b.at(i);
      final single = !b.isMagic(i) && s.every((c) => c == s.first);
      var emptyTried = false;
      for (var j = 0; j < b.count; j++) {
        if (b.isLocked(j)) continue;
        final isEmptyTube = !b.isMagic(j) && b.at(j).isEmpty;
        if (isEmptyTube) {
          if (emptyTried || single) continue;
          emptyTried = true;
        }
        final next = b.pour(i, j);
        if (next == null || !seen.add(next.key)) continue;
        (b.isMagic(j)
                ? toMagic
                : isEmptyTube
                ? toEmpty
                : toColor)
            .add(_Node(next, node, (i, j)));
      }
    }
    if (shuffle != null) {
      for (final l in [toMagic, toEmpty, toColor]) {
        for (var i = l.length - 1; i > 0; i--) {
          final j = shuffle.next(i + 1);
          final t = l[i];
          l[i] = l[j];
          l[j] = t;
        }
      }
    }
    stack
      ..addAll(toMagic)
      ..addAll(toEmpty)
      ..addAll(toColor);
  }
  return const Solution.dead();
}

/// Generatore ripetibile: stesso seme, stesso livello su ogni telefono.
class SeededRandom {
  SeededRandom(int seed) : _s = seed & 0xFFFFFFFF;
  int _s;

  int next(int max) {
    _s = (_s + 0x6D2B79F5) & 0xFFFFFFFF;
    var t = _s;
    t = ((t ^ (t >> 15)) * (t | 1)) & 0xFFFFFFFF;
    t ^= (t + (((t ^ (t >> 7)) * (t | 61)) & 0xFFFFFFFF)) & 0xFFFFFFFF;
    return ((t ^ (t >> 14)) & 0xFFFFFFFF) % max;
  }
}

const levelCount = 100;
const levelsPerGroup = 20;

/// Ogni 5 livelli si vince una medaglia.
const levelsPerMedal = 5;

class LevelSpec {
  const LevelSpec(
    this.difficulty,
    this.colors,
    this.empty, {
    this.hidden = false,
    this.lockedEmpty = 0,
    this.lockedFull = 0,
  });

  /// Livelli casuali: sfida del giorno e amici.
  factory LevelSpec.of(Difficulty d) => switch (d) {
    Difficulty.facile => LevelSpec(d, 5, 2),
    Difficulty.medio => LevelSpec(d, 6, 1),
    Difficulty.difficile => LevelSpec(d, 7, 1),
    Difficulty.esperto => LevelSpec(d, 8, 1, hidden: true),
    Difficulty.maestro => LevelSpec(d, 8, 1, hidden: true, lockedFull: 1),
  };

  /// Il percorso: ogni 5 livelli cambia qualcosa.
  factory LevelSpec.level(int n) {
    final d = Difficulty.values[((n - 1) ~/ levelsPerGroup).clamp(0, 4)];
    final step = (n - 1) % levelsPerMedal;
    return switch ((n - 1) ~/ levelsPerMedal) {
      0 => LevelSpec(d, 3 + step.clamp(0, 2), step < 2 ? 2 : 1),
      1 => LevelSpec(d, step < 2 ? 5 : 6, 1),
      2 => LevelSpec(d, 6, 1, lockedEmpty: 1),
      3 => LevelSpec(d, 6, 1, hidden: true),
      4 => LevelSpec(d, 7, 1),
      5 => LevelSpec(d, 6, 1, lockedFull: 1),
      6 => LevelSpec(d, 7, 1, hidden: true, lockedEmpty: 1),
      7 => LevelSpec(d, 7, 1, lockedFull: 1),
      8 => LevelSpec(d, 8, 1),
      9 => LevelSpec(d, 7, 1, hidden: true),
      10 => LevelSpec(d, 8, 1, lockedEmpty: 1),
      11 => LevelSpec(d, 7, 1, hidden: true, lockedFull: 1),
      12 => LevelSpec(d, 8, 1, lockedFull: 1),
      13 => LevelSpec(d, 8, 1, hidden: true),
      14 => LevelSpec(d, 7, 1, lockedFull: 2),
      15 => LevelSpec(d, 8, 1, hidden: true, lockedEmpty: 1),
      16 => LevelSpec(d, 8, 1, lockedFull: 1),
      17 => LevelSpec(d, 8, 1, hidden: true),
      18 => LevelSpec(d, 8, 1, hidden: true, lockedFull: 1),
      _ => LevelSpec(d, 8, 1, hidden: true, lockedFull: 2),
    };
  }

  final Difficulty difficulty;
  final int colors;
  final int empty;

  /// Si vede solo il colore in cima.
  final bool hidden;
  final int lockedEmpty;
  final int lockedFull;

  /// Nei livelli difficili l'aiuto è il contenitore magico.
  bool get hasMagic => colors >= 7 || lockedFull > 0;
}

/// Mescola i colori senza controllare se si può risolvere.
Board shuffled(LevelSpec spec, SeededRandom rnd) {
  for (;;) {
    final units = [
      for (var c = 0; c < spec.colors; c++)
        for (var k = 0; k < capacity; k++) c,
    ];
    for (var i = units.length - 1; i > 0; i--) {
      final j = rnd.next(i + 1);
      final t = units[i];
      units[i] = units[j];
      units[j] = t;
    }
    final b = Board(
      [
        for (var i = 0; i < spec.colors; i++)
          units.sublist(i * capacity, (i + 1) * capacity),
        for (var i = 0; i < spec.empty + spec.lockedEmpty; i++) <int>[],
      ],
      null,
      [
        if (spec.lockedEmpty + spec.lockedFull > 0) ...[
          for (var i = 0; i < spec.colors; i++)
            i >= spec.colors - spec.lockedFull ? spec.colors - i : 0,
          for (var i = 0; i < spec.empty; i++) 0,
          for (var i = 0; i < spec.lockedEmpty; i++) 2,
        ],
      ],
    );
    if (!b.tubes.any(isDone)) return b;
  }
}

/// Crea un livello che ha sicuramente una soluzione.
Board generate(LevelSpec spec, int seed) {
  final rnd = SeededRandom(seed * 7919 + spec.colors * 31 + spec.empty);
  for (;;) {
    final b = shuffled(spec, rnd);
    if (solve(b).moves != null) return b;
  }
}

/// Codice di 8 caratteri per sfidare un amico sullo stesso livello.
class FriendCode {
  const FriendCode(this.difficulty, this.seed, [this.target = 0]);

  static const letters = 'FMDEX';
  static const alphabet = '23456789ABCDEFGHJKLMNPQRSTUVWXYZ';
  static const maxSeed = 32 * 32 * 32 * 32 * 32;

  static FriendCode? parse(String raw) {
    final s = raw.toUpperCase().replaceAll(RegExp('[^0-9A-Z]'), '');
    if (s.length != 8) return null;
    final d = letters.indexOf(s[0]);
    if (d < 0) return null;
    int? read(String t) {
      var v = 0;
      for (final ch in t.split('')) {
        final k = alphabet.indexOf(ch);
        if (k < 0) return null;
        v = v * 32 + k;
      }
      return v;
    }

    final seed = read(s.substring(1, 6)), target = read(s.substring(6));
    if (seed == null || target == null) return null;
    return FriendCode(Difficulty.values[d], seed, target);
  }

  final Difficulty difficulty;
  final int seed;

  /// Mosse da battere; 0 se nessuno ha ancora giocato.
  final int target;

  @override
  String toString() {
    String write(int v, int len) {
      var s = '';
      for (var i = 0; i < len; i++) {
        s = alphabet[v % 32] + s;
        v ~/= 32;
      }
      return s;
    }

    final s =
        difficulty.letter + write(seed, 5) + write(math.min(target, 1023), 2);
    return '${s.substring(0, 4)}-${s.substring(4)}';
  }
}
