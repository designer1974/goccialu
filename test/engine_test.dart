import 'package:flutter_test/flutter_test.dart';
import 'package:goccialu/engine.dart';
import 'package:goccialu/game.dart';
import 'package:goccialu/levels.dart';

void main() {
  test('tutti i 100 livelli hanno una soluzione valida', () {
    expect(levelData.length, levelCount);
    for (var n = 1; n <= levelCount; n++) {
      final spec = LevelSpec.level(n);
      var b = Board.decode(levelData[n - 1].$1);
      expect(b.encode(), levelData[n - 1].$1);
      expect(b.tubes.length, spec.colors + spec.empty + spec.lockedEmpty);
      for (final (i, j) in solve(b).moves!) {
        b = b.pour(i, j)!;
      }
      expect(b.solved, isTrue, reason: 'livello $n');
    }
  });

  test('ogni difficoltà crea livelli casuali in poco tempo', () {
    for (final d in Difficulty.values) {
      for (var s = 1; s <= 5; s++) {
        final spec = LevelSpec.of(d);
        expect(generate(spec, s).encode(), generate(spec, s).encode());
      }
    }
  });

  test('il lucchetto si apre dopo i colori richiesti', () {
    const b = Board(
      [
        [0, 0, 0],
        [0],
        [1, 1],
      ],
      null,
      [0, 0, 1],
    );
    expect(b.isLocked(2), isTrue);
    expect(b.pour(2, 1), isNull);
    final open = b.pour(1, 0)!;
    expect(open.isLocked(2), isFalse);
    expect(open.pour(2, 1)!.encode(), '0000/11/#001');
    expect(Board.decode(b.encode()).encode(), b.encode());
  });

  test('troppe mosse tolgono una stella', () {
    final spec = LevelSpec.level(1);
    final start = Board.decode(levelData[0].$1);
    final ok = Game(spec, start, target: 99),
        late = Game(spec, start, target: 1);
    for (final (i, j) in solve(start).moves!) {
      for (final g in [ok, late]) {
        g.tap(i);
        g.tap(j);
      }
    }
    expect(ok.won, isTrue);
    expect(ok.stars, 3);
    expect(late.stars, 2);
  });

  test('si versa solo sullo stesso colore o in un vaso vuoto', () {
    const b = Board([
      [0, 1],
      [1],
      [2],
      [],
      [3, 3, 3, 3],
    ]);
    expect(b.pour(0, 1)!.encode(), '0/11/2//3333');
    expect(b.pour(0, 2), isNull);
    expect(b.pour(0, 3)!.encode(), '0/1/2/1/3333');
    expect(b.pour(4, 3), isNull);
  });

  test('il magico accetta ogni colore e sparisce quando si svuota', () {
    var b =
        const Board([
          [0, 1],
          [0, 2],
          [],
        ]).withMagic();
    b = b.pour(0, 3)!;
    b = b.pour(1, 3)!;
    expect(b.magic, [1, 2]);
    expect(b.solved, isFalse);
    expect(Board.decode(b.encode()).encode(), b.encode());
    b = b.pour(3, 2)!;
    b = b.pour(3, 3) ?? b;
    expect(b.magic, [1]);
    b = b.pour(1, 0)!.pour(3, 1)!;
    expect(b.magic, isNull);
  });

  test('seguendo i consigli si vince; il magico si usa una volta', () {
    final spec = LevelSpec.of(Difficulty.difficile);
    final g = Game(spec, generate(spec, 7));
    expect(g.useHelper(), isTrue);
    expect(g.useHelper(), isFalse);
    var guard = 0;
    while (!g.won && guard++ < 200) {
      expect(g.useHint(), isTrue);
      g.tap(g.hint!.$2);
    }
    expect(g.won, isTrue);
    expect(g.helperUsed, isTrue);
    expect(g.stars, 1);
  });

  test('da un vicolo cieco si torna a una strada aperta', () {
    final spec = LevelSpec.of(Difficulty.difficile);
    var found = 0, saved = 0;
    for (var s = 1; s <= 40; s++) {
      final g = Game(spec, generate(spec, s));
      final r = SeededRandom(s);
      for (var k = 0; k < 60; k++) {
        g.tap(r.next(g.board.count));
        if (g.outlook != Outlook.dead) continue;
        found++;
        if (g.helperSaves) saved++;
        final back = g.stepsBack;
        expect(back, greaterThan(0));
        g.goTo(g.pos - back);
        expect(g.outlook, isNot(Outlook.dead));
        break;
      }
    }
    expect(found, greaterThan(0));
    expect(saved, greaterThan(0));
  });

  test('salva e riprende la partita', () {
    final spec = LevelSpec.of(Difficulty.esperto);
    final g = Game(spec, generate(spec, 3));
    g.useHint();
    g.tap(g.hint!.$2);
    final r = Game.restore(spec, g.toJson())!;
    expect(r.board.encode(), g.board.encode());
    expect(r.hidden, g.hidden);
    expect(Game.restore(spec, {'h': 'rotto'}), isNull);
  });

  test('il codice amico va e torna', () {
    const c = FriendCode(Difficulty.difficile, 123456, 22);
    final p = FriendCode.parse(c.toString().toLowerCase())!;
    expect((p.difficulty, p.seed, p.target), (c.difficulty, 123456, 22));
    expect(FriendCode.parse('ciao'), isNull);
  });
}
