// Sceglie i 100 livelli, dal più facile al più difficile, da copiare in lib/levels.dart.
// La difficoltà è misurata: un giocatore finto prova ogni livello tante volte.
import 'dart:io';
import 'dart:math' as math;

import 'package:goccialu/engine.dart';

double winRate(Board start, SeededRandom r, int games) {
  var wins = 0;
  for (var g = 0; g < games; g++) {
    var b = start;
    for (var k = 0; k < 120; k++) {
      if (b.solved) {
        wins++;
        break;
      }
      final good = <Board>[], other = <Board>[];
      for (var i = 0; i < b.count; i++) {
        for (var j = 0; j < b.count; j++) {
          final n = b.pour(i, j);
          if (n == null) continue;
          final s = b.at(i);
          if (b.at(j).isEmpty) {
            if (!s.every((c) => c == s.first)) other.add(n);
          } else {
            good.add(n);
          }
        }
      }
      final l =
          good.isNotEmpty && (other.isEmpty || r.next(10) < 8) ? good : other;
      if (l.isEmpty) break;
      b = l[r.next(l.length)];
    }
  }
  return wins / games;
}

/// Uso: crea_livelli [parte] [parti] — le parti si calcolano in parallelo.
void main(List<String> args) {
  final part = args.isEmpty ? 0 : int.parse(args[0]);
  final parts = args.length < 2 ? 1 : int.parse(args[1]);
  for (var n = 1; n <= levelCount; n++) {
    if (n % parts != part) continue;
    final spec = LevelSpec.level(n);
    final r = SeededRandom(n * 1009);
    final target = .9 * math.pow(.004 / .9, math.pow((n - 1) / 99, .6));
    Board? best;
    var gap = 1e9, rate = 0.0, tried = 0;
    while (tried < 40) {
      final b = shuffled(spec, r);
      if (solve(b, limit: 8000).moves == null) continue;
      tried++;
      final w = winRate(b, r, 200);
      final d = (math.log(w + .003) - math.log(target + .003)).abs();
      if (d < gap) {
        gap = d;
        best = b;
        rate = w;
      }
    }
    var par = solve(best!).moves!.length;
    for (var k = 0; k < 200; k++) {
      final m = solve(best, limit: 2000, shuffle: r).moves;
      if (m != null) par = math.min(par, m.length);
    }
    stdout.writeln(
      '$n ${best.encode()} ${par + 3} ${(rate * 100).toStringAsFixed(1)}',
    );
  }
}
