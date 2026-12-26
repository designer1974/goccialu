import 'package:flutter_test/flutter_test.dart';
import 'package:goccialu/engine.dart';
import 'package:goccialu/game.dart';

void main() {
  test('tutti i 40 livelli hanno una soluzione valida', () {
    for (var n = 1; n <= 40; n++) {
      var b = generate(LevelSpec.level(n), n);
      expect(b.encode(), generate(LevelSpec.level(n), n).encode());
      for (final (i, j) in solve(b).moves!) {
        b = b.pour(i, j)!;
      }
      expect(b.solved, isTrue, reason: 'livello $n');
    }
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
        g.tap(r.next(7));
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
