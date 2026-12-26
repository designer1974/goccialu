/// Una partita in corso: storia delle mosse, selezione, aiuti e consigli.
library;

import 'dart:math' as math;

import 'engine.dart';

class Pour {
  const Pour(this.from, this.to, this.before, this.after);
  final int from;
  final int to;
  final Board before;
  final Board after;

  int get color => before.at(from).last;
  int get amount =>
      after.isMagic(to) || !before.isMagic(to)
          ? after.at(to).length - before.at(to).length
          : 0;
  bool get filled => !before.isMagic(to) && isDone(after.tubes[to]);
}

enum Outlook { open, dead, unknown }

class Game {
  Game(this.spec, Board start, {this.target}) : history = [start] {
    hidden = [
      for (final t in start.tubes) spec.hidden ? math.max(0, t.length - 1) : 0,
    ];
  }

  /// Riprende una partita salvata; null se i dati non sono validi.
  static Game? restore(
    LevelSpec spec,
    Map<String, dynamic> data, {
    int? target,
  }) {
    try {
      final boards =
          (data['h'] as List).map((e) => Board.decode(e as String)).toList();
      final g = Game(spec, boards.first, target: target);
      for (final b in boards) {
        g._reveal(b);
      }
      g.history = boards;
      g.pos = (data['p'] as int).clamp(0, boards.length - 1);
      g.hints = data['a'] as int;
      return g.board.solved ? null : g;
    } catch (_) {
      return null;
    }
  }

  Map<String, dynamic> toJson() => {
    'h': [for (final b in history) b.encode()],
    'p': pos,
    'a': hints,
  };

  final LevelSpec spec;

  /// Mosse massime per le 3 stelle; null se non contano.
  final int? target;
  List<Board> history;
  int pos = 0;
  int? selected;
  Move? hint;
  int hints = 0;
  late final List<int> hidden;
  final Map<String, Solution> _memo = {};

  Board get board => history[pos];
  bool get won => board.solved;

  bool _hasHelper(Board b) =>
      b.magic != null || b.tubes.length > history.first.tubes.length;

  /// L'aiuto vale una volta sola: resta usato anche quando il magico sparisce.
  bool get helperUsed => history.take(pos + 1).any(_hasHelper);
  int get moves => pos - (helperUsed ? 1 : 0);
  int get aids => hints + (helperUsed ? 1 : 0);
  int get stars {
    final late = target != null && moves > target!;
    return (3 - (late ? 1 : 0) - (aids > 0 ? 1 : 0) - (aids > 2 ? 1 : 0)).clamp(
      1,
      3,
    );
  }

  int get colorsLeft => spec.colors - board.doneCount;

  /// Ricorda l'intera strada trovata: così i consigli successivi proseguono
  /// sullo stesso percorso e non girano in tondo.
  Solution _solution(Board b) {
    final known = _memo[b.encode()];
    if (known != null) return known;
    final s = solve(b);
    _memo[b.encode()] = s;
    var at = b;
    final path = s.moves ?? const <Move>[];
    for (var i = 0; i < path.length; i++) {
      at = at.pour(path[i].$1, path[i].$2)!;
      _memo[at.encode()] = Solution.found(path.sublist(i + 1));
    }
    return s;
  }

  Outlook get outlook {
    if (won) return Outlook.open;
    final s = _solution(board);
    return s.isDead
        ? Outlook.dead
        : (s.moves == null ? Outlook.unknown : Outlook.open);
  }

  /// Quante posizioni indietro si trova di nuovo una strada aperta.
  int get stepsBack {
    var n = 0;
    while (n < pos && _solution(history[pos - n]).isDead) {
      n++;
    }
    return n;
  }

  Board get _withHelper => spec.hasMagic ? board.withMagic() : board.withTube();

  /// True se l'aiuto, usato adesso, riapre la partita.
  bool get helperSaves => !helperUsed && _solution(_withHelper).moves != null;

  void _reveal(Board b) {
    for (var i = 0; i < hidden.length; i++) {
      final t = b.tubes[i];
      hidden[i] =
          isDone(t) ? 0 : math.min(hidden[i], math.max(0, t.length - 1));
    }
  }

  void _push(Board b) {
    history = [...history.take(pos + 1), b];
    pos++;
    selected = null;
    hint = null;
    _reveal(b);
  }

  /// Tocco su un vaso. Restituisce il travaso, se è avvenuto.
  Pour? tap(int i) {
    if (won || i >= board.count) return null;
    final from = selected;
    if (from == null) {
      if (board.canTake(i)) selected = i;
      if (hint?.$1 != i) hint = null;
      return null;
    }
    final next = board.pour(from, i);
    if (next != null) {
      final p = Pour(from, i, board, next);
      _push(next);
      return p;
    }
    selected = i != from && board.canTake(i) ? i : null;
    hint = null;
    return null;
  }

  bool useHint() {
    final path = won ? null : _solution(board).moves;
    if (path == null || path.isEmpty) return false;
    if (hint == null) hints++;
    hint = path.first;
    selected = path.first.$1;
    return true;
  }

  bool useHelper() {
    if (won || helperUsed) return false;
    _push(_withHelper);
    return true;
  }

  void goTo(int p) {
    pos = p.clamp(0, history.length - 1);
    selected = null;
    hint = null;
  }

  void restart() {
    history = [history.first];
    hints = 0;
    goTo(0);
  }
}
