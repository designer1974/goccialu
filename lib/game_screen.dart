import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'engine.dart';
import 'game.dart';
import 'i18n.dart';
import 'levels.dart';
import 'store.dart';
import 'theme.dart';
import 'ui.dart';
import 'vessel.dart';

enum GameMode { livello, giorno, zen, tempo, amici }

/// Che cosa si gioca: serve anche a far ripartire la schermata.
class Session {
  const Session(this.mode, {this.level = 0, this.code});
  final GameMode mode;
  final int level;
  final FriendCode? code;
}

const _timedSeconds = 180;

class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    required this.session,
    required this.onExit,
    required this.onPlay,
  });

  final Session session;
  final VoidCallback onExit;
  final ValueChanged<Session> onPlay;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with TickerProviderStateMixin {
  late final AnimationController _pour;
  late final AnimationController _joy;
  late final AnimationController _glow;
  late Game _game;
  late int _seed;
  Pour? _pouring;
  int? _joyful;
  bool _finished = false;
  bool _timeUp = false;
  int _solved = 0;
  int _left = _timedSeconds;
  int _gained = 0;
  Timer? _clock;
  Timer? _winDelay;
  String? _note;

  Session get _s => widget.session;

  @override
  void initState() {
    super.initState();
    _pour = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 620),
    )..addStatusListener((s) {
      if (s == AnimationStatus.completed) _endPour();
    });
    _joy = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _glow = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );
    final now = DateTime.now();
    _seed = switch (_s.mode) {
      GameMode.livello => _s.level,
      GameMode.giorno => now.year * 10000 + now.month * 100 + now.day,
      GameMode.zen => store.zenSeed,
      GameMode.tempo => math.Random().nextInt(1 << 24),
      GameMode.amici => _s.code!.seed,
    };
    _start(resume: true);
    if (_s.mode == GameMode.tempo) {
      _clock = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    }
  }

  LevelSpec get _spec => switch (_s.mode) {
    GameMode.livello => LevelSpec.level(_s.level),
    GameMode.giorno => LevelSpec.of(
      const [
        Difficulty.medio,
        Difficulty.medio,
        Difficulty.difficile,
        Difficulty.difficile,
        Difficulty.esperto,
        Difficulty.esperto,
        Difficulty.maestro,
      ][DateTime.now().weekday - 1],
    ),
    GameMode.zen => const LevelSpec(Difficulty.facile, 6, 2),
    GameMode.tempo => LevelSpec.of(Difficulty.facile),
    GameMode.amici => LevelSpec.of(_s.code!.difficulty),
  };

  void _start({bool resume = false}) {
    final spec = _spec;
    final data = store.saved;
    Game? old;
    if (_s.mode == GameMode.livello) {
      final (board, target) = levelData[_s.level - 1];
      if (resume && data?['level'] == _s.level && data?['v'] == levelSet) {
        old = Game.restore(spec, data!, target: target);
      }
      _game = old ?? Game(spec, Board.decode(board), target: target);
    } else {
      _game = Game(spec, generate(spec, _seed));
    }
    _pouring = null;
    _joyful = null;
    _finished = false;
    _note = null;
  }

  @override
  void dispose() {
    _clock?.cancel();
    _winDelay?.cancel();
    _pour.dispose();
    _joy.dispose();
    _glow.dispose();
    super.dispose();
  }

  bool get _still => MediaQuery.disableAnimationsOf(context);

  void _tick() {
    if (_timeUp) return;
    setState(() => _left--);
    if (_left > 0) return;
    _clock?.cancel();
    _winDelay?.cancel();
    if (_solved > store.bestTimed) store.bestTimed = _solved;
    store.save();
    setState(() => _timeUp = true);
  }

  void _autosave() {
    if (_s.mode != GameMode.livello || _game.won) return;
    store.saved = {..._game.toJson(), 'level': _s.level, 'v': levelSet};
    store.save();
  }

  void _tapVessel(int i) {
    if (_finished || _timeUp) return;
    if (_pouring != null) _endPour();
    setState(() {
      _note = null;
      final p = _game.tap(i);
      if (p == null) {
        Feel.play(Sfx.tocco);
        return;
      }
      Feel.play(Sfx.travaso);
      _pouring = p;
      if (_still) {
        _endPour();
      } else {
        _pour.forward(from: 0);
      }
    });
  }

  /// Chiamata alla fine del travaso, o prima se l'utente tocca di nuovo.
  void _endPour() {
    final p = _pouring;
    if (p == null) return;
    _pouring = null;
    _pour.stop();
    if (p.filled) {
      _joyful = p.to;
      Feel.play(Sfx.pieno);
      Feel.buzz();
      if (_still) {
        _joy.value = 1;
      } else {
        _joy.forward(from: 0);
      }
    }
    _autosave();
    if (_game.won) _win();
    if (mounted) setState(() {});
  }

  void _win() {
    _finished = true;
    _gained = _game.stars;
    if (_s.mode == GameMode.tempo) _solved++;
    if (_s.mode == GameMode.zen) store.zenSeed++;
    final before = _s.mode == GameMode.livello ? store.medalSteps(_s.level) : 0;
    store.recordWin(
      level: _s.mode == GameMode.livello ? _s.level : null,
      isDaily: _s.mode == GameMode.giorno,
      gained: _gained,
      clean: _game.aids == 0,
    );
    _medal =
        _s.mode == GameMode.livello &&
        before < levelsPerMedal &&
        store.medalSteps(_s.level) == levelsPerMedal;
    _winDelay = Timer(const Duration(milliseconds: 1100), () {
      if (!mounted || _timeUp) return;
      Feel.play(Sfx.vittoria);
      setState(() {
        if (_s.mode == GameMode.tempo) {
          _seed++;
          _start();
        } else {
          _showWin = true;
        }
      });
    });
  }

  bool _showWin = false;
  bool _medal = false;
  bool _help = false;

  /// Nei gruppi difficili il gioco non avvisa da solo dei vicoli ciechi.
  bool get _warns =>
      _s.mode != GameMode.livello ||
      _game.spec.difficulty.index < Difficulty.difficile.index;

  void _change(VoidCallback f) {
    if (_finished || _timeUp) return;
    if (_pouring != null) _endPour();
    if (_finished) return;
    setState(() {
      _note = null;
      f();
    });
    _autosave();
  }

  void _helper() => _change(() {
    if (_game.useHelper()) Feel.play(Sfx.magico);
  });

  void _hint() => _change(() {
    if (_game.useHint()) return;
    _note =
        _game.outlook == Outlook.dead
            ? t(_game.helperSaves ? 'stuckHelp' : 'noSolution', _helperName)
            : t('tooHard');
  });

  @override
  Widget build(BuildContext context) {
    final hasMagic = _game.board.magic != null;
    if (hasMagic && !_glow.isAnimating && !_still) {
      _glow.repeat();
    } else if (!hasMagic && _glow.isAnimating) {
      _glow.stop();
    }
    return ColoredBox(
      color: store.look.ground,
      child: Stack(
        children: [
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              child: Column(
                children: [
                  _header(),
                  const SizedBox(height: 10),
                  _goal(),
                  const SizedBox(height: 8),
                  _status(),
                  Expanded(child: _board()),
                  Timeline(
                    position: _game.pos,
                    length: _game.history.length - 1,
                    onChanged: (p) => _change(() => _game.goTo(p)),
                  ),
                  const SizedBox(height: 10),
                  _buttons(),
                ],
              ),
            ),
          ),
          if (_showWin || _timeUp) Positioned.fill(child: _result()),
          if (_help)
            Positioned.fill(
              child: HelpSheet(onClose: () => setState(() => _help = false)),
            ),
        ],
      ),
    );
  }

  Widget _header() {
    final name = switch (_s.mode) {
      GameMode.livello => t('level', _s.level),
      GameMode.giorno => t('daily'),
      GameMode.zen => t('zen'),
      GameMode.tempo => '${_left ~/ 60}:${'${_left % 60}'.padLeft(2, '0')}',
      GameMode.amici => t('friends'),
    };
    final m = _game.moves;
    final target = _game.target ?? _s.code?.target ?? 0;
    final sub = switch (_s.mode) {
      GameMode.zen => t('zenSub'),
      GameMode.tempo => t('solved', _solved),
      _ => target > 0 ? t('movesOf', m, target) : t('moves', m),
    };
    return Row(
      children: [
        RoundIcon(label: t('exit'), icon: IconKind.back, onTap: widget.onExit),
        Expanded(
          child: Column(
            children: [
              FittedBox(
                child: Text(
                  name,
                  style: title.copyWith(fontSize: 19, color: white),
                ),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  sub,
                  style: body.copyWith(fontSize: 15, color: white),
                ),
              ),
            ],
          ),
        ),
        RoundIcon(
          label: t('howto'),
          icon: IconKind.question,
          onTap: () => setState(() => _help = true),
        ),
        const SizedBox(width: 6),
        RoundIcon(
          label: t('symbols'),
          icon: IconKind.symbols,
          on: store.symbols,
          onTap:
              () => setState(() {
                store.symbols = !store.symbols;
                store.save();
              }),
        ),
      ],
    );
  }

  String get _helperName => t(_game.spec.hasMagic ? 'magic' : 'extra');

  /// Quanto manca: colori da finire e medaglia ogni 5 livelli.
  Widget _goal() {
    final all = _game.spec.colors, left = _game.colorsLeft;
    final text = strong.copyWith(fontSize: 15, color: white);
    final steps = store.medalSteps(_s.level);
    return Column(
      children: [
        Row(
          children: [
            Expanded(child: Text(t('left', left), style: text)),
            if (_s.mode == GameMode.livello)
              Semantics(
                label: t('toMedal', steps, levelsPerMedal),
                excludeSemantics: true,
                child: Row(
                  children: [
                    Medal(size: 24, won: steps == levelsPerMedal),
                    const SizedBox(width: 6),
                    for (var i = 0; i < levelsPerMedal; i++)
                      Container(
                        width: 12,
                        height: 12,
                        margin: const EdgeInsetsDirectional.only(start: 3),
                        decoration: BoxDecoration(
                          color: i < steps ? yellow : ink,
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        EvenRow([
          for (var i = 0; i < all; i++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              height: 8,
              decoration: BoxDecoration(
                color: i < all - left ? yellow : ink,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
        ], gap: 4),
      ],
    );
  }

  Widget _status() {
    final g = _game;
    String text;
    var color = mint;
    VoidCallback? action;
    if (_note != null) {
      text = _note!;
      color = yellow;
    } else if (g.hint != null) {
      String name(int i) =>
          g.board.isMagic(i) ? t('magic') : t('vessel', i + 1);
      text = t('pour', name(g.hint!.$1), name(g.hint!.$2));
      color = yellow;
    } else if (_warns && g.outlook == Outlook.dead) {
      color = const Color(0xFFFFB0A5);
      if (g.helperSaves) {
        text = t('stuckHelp', _helperName);
        action = _helper;
      } else {
        final n = g.stepsBack;
        text = t('deadEnd', n);
        action = () => _change(() => g.goTo(g.pos - n));
      }
    } else if (g.board.magic != null) {
      text = t('magicInfo');
    } else if (g.pos == 0) {
      text = t('firstTap');
    } else {
      text = t(_warns ? 'stillOk' : 'noWarn');
    }
    final pill = Container(
      constraints: const BoxConstraints(minHeight: 40),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: strong.copyWith(fontSize: 15),
      ),
    );
    return action == null
        ? Semantics(liveRegion: true, child: pill)
        : Tap(label: text, onTap: action, child: pill);
  }

  Widget _board() => LayoutBuilder(
    builder:
        (context, box) => AnimatedBuilder(
          animation: Listenable.merge([_pour, _joy, _glow]),
          builder:
              (context, _) => BoardView(
                size: box.biggest,
                game: _game,
                pour: _pouring,
                progress: _pour.value,
                joyful: _joyful,
                joy: _joy.value,
                phase: _glow.value,
                onTap: _tapVessel,
              ),
        ),
  );

  Widget _buttons() {
    final g = _game;
    final used = g.helperUsed;
    return EvenRow([
      IconPill(
        t('undo'),
        IconKind.undo,
        onTap: g.pos == 0 ? null : () => _change(() => g.goTo(g.pos - 1)),
      ),
      IconPill(t('hint'), IconKind.bulb, color: coral, onTap: _hint),
      IconPill(
        t(used ? 'used' : (g.spec.hasMagic ? 'magicBtn' : 'extraBtn')),
        g.spec.hasMagic ? IconKind.magic : IconKind.plus,
        color: used ? ink : yellow,
        onTap: used ? null : _helper,
      ),
    ]);
  }

  Widget _result() {
    final m = _game.moves;
    final target = _s.code?.target ?? 0;
    final best = _game.target;
    final head = t(
      _timeUp
          ? 'timeUp'
          : _medal
          ? 'medalWon'
          : (target > 0 && m < target ? 'beat' : 'allDone'),
    );
    final text =
        _timeUp
            ? t('timedText', _solved, store.bestTimed)
            : target > 0
            ? t('beatText', m, target)
            : best == null
            ? t('moves', m)
            : _gained == 3
            ? t('movesOf', m, best)
            : '${t('moves', m)}\n${t('target3', best)}';
    final steps = store.medalSteps(_s.level);
    final canShare =
        !_timeUp && (_s.mode == GameMode.amici || _s.mode == GameMode.giorno);
    final isLast = _s.mode == GameMode.livello && _s.level == levelCount;
    return ColoredBox(
      color: yellow,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(head, style: title.copyWith(fontSize: 36)),
              const SizedBox(height: 12),
              Text(text, style: body.copyWith(fontSize: 18)),
              if (_s.mode == GameMode.livello) ...[
                const SizedBox(height: 14),
                Semantics(
                  label: t('starsOf', _gained),
                  child: Row(
                    children: [
                      for (var i = 0; i < 3; i++)
                        Padding(
                          padding: const EdgeInsetsDirectional.only(end: 6),
                          child: LineIcon(
                            IconKind.star,
                            size: 40,
                            color: i < _gained ? ink : const Color(0xFFE0A512),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  child: _medal ? _bigMedal() : _trophies(),
                ),
              ),
              if (_s.mode == GameMode.livello && !_medal) ...[
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        t('toMedal', steps, levelsPerMedal),
                        style: strong.copyWith(fontSize: 17),
                      ),
                    ),
                    for (var i = 0; i < levelsPerMedal; i++)
                      Container(
                        width: 18,
                        height: 18,
                        margin: const EdgeInsetsDirectional.only(end: 5),
                        decoration: BoxDecoration(
                          color: i < steps ? ink : const Color(0xFFE0A512),
                          shape: BoxShape.circle,
                        ),
                      ),
                    Medal(size: 40, won: steps == levelsPerMedal),
                  ],
                ),
                const SizedBox(height: 14),
              ],
              if (canShare) ...[
                Pill(
                  _copied ? t('copied', _code) : t('copy'),
                  color: white,
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: _code));
                    setState(() => _copied = true);
                  },
                ),
                const SizedBox(height: 10),
              ],
              switch (_s.mode) {
                GameMode.livello when !isLast => Pill(
                  t('level', _s.level + 1),
                  onTap:
                      () => widget.onPlay(
                        Session(GameMode.livello, level: _s.level + 1),
                      ),
                ),
                GameMode.zen => Pill(
                  t('again'),
                  onTap: () => widget.onPlay(const Session(GameMode.zen)),
                ),
                GameMode.tempo => Pill(
                  t('retry'),
                  onTap: () => widget.onPlay(const Session(GameMode.tempo)),
                ),
                _ => const SizedBox.shrink(),
              },
              if (_s.mode == GameMode.livello && _gained < 3) ...[
                const SizedBox(height: 10),
                Pill(t('replay'), color: white, onTap: () => widget.onPlay(_s)),
              ],
              const SizedBox(height: 10),
              Pill(t('home'), color: white, onTap: widget.onExit),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bigMedal() => LayoutBuilder(
    builder: (context, box) {
      final size = math.min(box.maxWidth * .7, box.maxHeight / 1.2);
      return Center(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: _still ? 1 : .2, end: 1),
          duration: const Duration(milliseconds: 900),
          curve: Curves.elasticOut,
          builder: (_, v, child) => Transform.scale(scale: v, child: child),
          child: Medal(size: size, won: true),
        ),
      );
    },
  );

  Widget _trophies() => LayoutBuilder(
    builder: (context, box) {
      final h = math.min(box.maxHeight, 220.0);
      return Center(
        child: SizedBox(
          height: h,
          width: math.min(box.maxWidth, h * 1.4),
          child: EvenRow([
            for (var i = 0; i < 3; i++)
              CustomPaint(
                size: Size.infinite,
                painter: VesselPainter(
                  shape: store.shape,
                  liquids: store.look.liquids,
                  layers: List.filled(4, Layer(const [0, 3, 2][i])),
                  thumb: 1,
                  capped: true,
                ),
              ),
          ], gap: 18),
        ),
      );
    },
  );

  bool _copied = false;
  String get _code =>
      FriendCode(_spec.difficulty, _seed, _game.moves).toString();
}

/// Disegna i vasi e il travaso in corso.
class BoardView extends StatelessWidget {
  const BoardView({
    super.key,
    required this.size,
    required this.game,
    required this.onTap,
    this.pour,
    this.progress = 0,
    this.joyful,
    this.joy = 0,
    this.phase = 0,
  });

  final Size size;
  final Game game;
  final ValueChanged<int> onTap;
  final Pour? pour;
  final double progress;
  final int? joyful;
  final double joy;
  final double phase;

  /// Posizione di ogni vaso, su una, due o tre righe centrate.
  static List<Rect> layout(Size size, int n) {
    final rows = n <= 4 ? 1 : (n <= 12 ? 2 : 3);
    final perRow = (n / rows).ceil();
    final gapX = perRow > 4 ? 8.0 : 14.0;
    const gapY = 34.0;
    final maxH = (size.height - 40 - gapY * (rows - 1)) / rows;
    final w = math.max(
      24.0,
      math.min(
        math.min(76.0, (size.width - gapX * (perRow - 1)) / perRow),
        maxH / 2.6,
      ),
    );
    final h = w * 2.6;
    final top = (size.height - rows * h - gapY * (rows - 1)) / 2 + 6;
    return [
      for (var i = 0; i < n; i++)
        () {
          final row = i ~/ perRow;
          final inRow = math.min(perRow, n - row * perRow);
          final left = (size.width - inRow * w - gapX * (inRow - 1)) / 2;
          return Rect.fromLTWH(
            left + (i % perRow) * (w + gapX),
            top + row * (h + gapY),
            w,
            h,
          );
        }(),
    ];
  }

  double get _flow => ((progress - .25) / .5).clamp(0.0, 1.0);

  List<Layer> _layers(Board b, int i) {
    final p = pour;
    if (p != null && i == p.to) {
      final t = p.after.at(i), old = p.before.at(i).length;
      return [
        for (var k = 0; k < t.length; k++)
          Layer(
            t[k],
            amount: k < old ? 1 : _flow,
            hidden: !b.isMagic(i) && _isHidden(i, k),
          ),
      ];
    }
    final t = b.at(i);
    final leaving = p != null && i == p.from ? p.amount : 0;
    return [
      for (var k = 0; k < t.length; k++)
        Layer(
          t[k],
          amount: k < t.length - leaving ? 1 : 1 - _flow,
          hidden: !b.isMagic(i) && _isHidden(i, k),
        ),
    ];
  }

  bool _isHidden(int tube, int k) =>
      tube < game.hidden.length && k < game.hidden[tube];

  String _describe(Board b, int i) {
    final c = b.at(i);
    final name = b.isMagic(i) ? t('magic') : t('vessel', i + 1);
    if (b.isLocked(i)) {
      return '$name, ${t('lockedC', b.lockOf(i) - b.doneCount)}';
    }
    if (c.isEmpty) return '$name, ${t('empty')}';
    return '$name: ${[for (var k = c.length - 1; k >= 0; k--) !b.isMagic(i) && _isHidden(i, k) ? t('hiddenC') : t('c${c[k]}')].join(', ')}';
  }

  @override
  Widget build(BuildContext context) {
    final p = pour;
    final b = p?.before ?? game.board;
    final rects = layout(size, b.count);
    final order = [
      for (var i = 0; i < b.count; i++)
        if (i != p?.from) i,
    ];

    // Movimento del vaso che versa: si alza, si inclina, torna a posto.
    var shift = Offset.zero, angle = 0.0;
    if (p != null) {
      final a = rects[p.from], z = rects[p.to];
      final right =
          a.center.dx == z.center.dx
              ? z.center.dx > size.width / 2
              : a.center.dx < z.center.dx;
      final lift = Curves.easeInOut.transform(
        progress < .25
            ? progress / .25
            : (progress > .75 ? (1 - progress) / .25 : 1),
      );
      final full = (right ? 1 : -1) * 1.3;
      final mouth = Offset(math.sin(full), -math.cos(full)) * (a.height / 2);
      final goal = Offset(z.center.dx, z.top - 14) - mouth;
      angle = full * lift;
      shift = (goal - a.center) * lift;
    }

    Widget vessel(int i) {
      final isMagic = b.isMagic(i);
      final done = !isMagic && isDone(b.at(i)) && p?.to != i;
      final isJoyful = joyful == i && done;
      final v = isJoyful ? joy : 1.0;
      final active =
          p == null &&
          (game.selected == i || game.hint?.$1 == i || game.hint?.$2 == i);
      final wobble =
          isJoyful ? math.sin(v * math.pi * 14) * .11 * (1 - v) : 0.0;
      final moving = p?.from == i;
      final offset =
          moving
              ? shift
              : Offset(wobble * 40, p == null && game.selected == i ? -14 : 0);
      return Positioned.fromRect(
        key: ValueKey(i),
        rect: rects[i].shift(offset),
        child: Semantics(
          container: true,
          button: true,
          selected: game.selected == i,
          label: _describe(b, i),
          onTap: () => onTap(i),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onTap(i),
            child: Transform.rotate(
              angle: moving ? angle : wobble,
              child: CustomPaint(
                size: Size.infinite,
                painter: VesselPainter(
                  shape: isMagic ? magicShape : store.shape,
                  liquids: store.look.liquids,
                  layers: _layers(b, i),
                  angle: moving ? angle : wobble,
                  edge: active ? coral : ink,
                  symbols: store.symbols,
                  thumb: done ? Curves.elasticOut.transform(v) : 0,
                  capped: done,
                  magic: isMagic,
                  phase: phase,
                  lock: b.isLocked(i) ? b.lockOf(i) - b.doneCount : 0,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Stack(
      clipBehavior: Clip.none,
      children: [
        for (final i in order) vessel(i),
        if (p != null && _flow > 0 && _flow < 1)
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _StreamPainter(
                  color: store.look.liquids[p.color],
                  from: Offset(rects[p.to].center.dx, rects[p.to].top - 14),
                  to: Offset(
                    rects[p.to].center.dx,
                    rects[p.to].top +
                        rects[p.to].height *
                            (.98 -
                                .81 *
                                    (p.before.at(p.to).length +
                                        p.amount * _flow) /
                                    4) +
                        2,
                  ),
                ),
              ),
            ),
          ),
        if (p != null) vessel(p.from),
      ],
    );
  }
}

class _StreamPainter extends CustomPainter {
  const _StreamPainter({
    required this.color,
    required this.from,
    required this.to,
  });
  final Color color;
  final Offset from;
  final Offset to;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawLine(
    from,
    to,
    Paint()
      ..color = color
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round,
  );

  @override
  bool shouldRepaint(_StreamPainter o) => true;
}

/// Linea del tempo: si trascina per rivedere e riprendere ogni mossa.
class Timeline extends StatelessWidget {
  const Timeline({
    super.key,
    required this.position,
    required this.length,
    required this.onChanged,
  });

  final int position;
  final int length;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final label = body.copyWith(fontSize: 14, color: white);
    return Column(
      children: [
        Row(
          children: [
            Expanded(child: Text(t('timeline'), style: label)),
            Text(t('of', position, length), style: label),
          ],
        ),
        Directionality(
          textDirection: TextDirection.ltr,
          child: LayoutBuilder(
            builder: (context, box) {
              final width = box.maxWidth - 24;
              void pick(Offset o) {
                if (length == 0) return;
                final p = ((o.dx - 12) / width * length).round().clamp(
                  0,
                  length,
                );
                if (p != position) onChanged(p);
              }

              final x = length == 0 ? 0.0 : width * position / length;
              return Semantics(
                slider: true,
                label: t('timeline'),
                value: '$position',
                increasedValue: '${math.min(length, position + 1)}',
                decreasedValue: '${math.max(0, position - 1)}',
                onIncrease: () => onChanged(math.min(length, position + 1)),
                onDecrease: () => onChanged(math.max(0, position - 1)),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (d) => pick(d.localPosition),
                  onHorizontalDragUpdate: (d) => pick(d.localPosition),
                  child: SizedBox(
                    height: 40,
                    child: Stack(
                      alignment: Alignment.centerLeft,
                      children: [
                        Container(
                          height: 8,
                          margin: const EdgeInsets.symmetric(horizontal: 8),
                          decoration: BoxDecoration(
                            color: ink,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        Container(
                          height: 8,
                          width: x + 4,
                          margin: const EdgeInsets.only(left: 8),
                          decoration: BoxDecoration(
                            color: yellow,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        Positioned(
                          left: x,
                          child: Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              color: yellow,
                              shape: BoxShape.circle,
                              border: Border.all(color: ink, width: 4),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
