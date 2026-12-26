import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'engine.dart';
import 'game_screen.dart';
import 'i18n.dart';
import 'store.dart';
import 'theme.dart';
import 'ui.dart';
import 'update.dart';
import 'vessel.dart';

String _weekday(int i) => t('wd')[i];

List<DateTime> _week() {
  final n = DateTime.now();
  return [
    for (var i = 1; i <= 7; i++)
      DateTime(n.year, n.month, n.day - n.weekday + i),
  ];
}

/// Pagina che scorre se lo schermo è basso e altrimenti riempie l'altezza.
class _Page extends StatelessWidget {
  const _Page({required this.color, required this.children});
  final Color color;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: color,
    child: SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        children: children,
      ),
    ),
  );
}

/// Pagina iniziale fissa: il disegno prende lo spazio che resta.
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.onPlay,
    required this.onFriends,
    required this.onHelp,
  });
  final ValueChanged<Session> onPlay;
  final VoidCallback onFriends;
  final VoidCallback onHelp;

  @override
  Widget build(BuildContext context) {
    final level = store.currentLevel;
    final spec = LevelSpec.level(level);
    final today = dayKey(DateTime.now());
    final streak = store.streak;
    return ColoredBox(
      color: white,
      child: Column(
        children: [
          Expanded(
            child: ColoredBox(
              color: store.look.ground,
              child: SafeArea(
                bottom: false,
                child: ClipRect(
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: CustomPaint(
                          painter: _HeroPainter(store.look, store.shape),
                        ),
                      ),
                      Positioned(
                        left: 16,
                        right: 16,
                        top: 12,
                        child: Row(
                          children: [
                            Expanded(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: AlignmentDirectional.centerStart,
                                child: Text(
                                  'Goccialù',
                                  style: title.copyWith(
                                    fontSize: 19,
                                    color: white,
                                  ),
                                ),
                              ),
                            ),
                            Semantics(
                              label:
                                  '${t('stars', store.totalStars)}, '
                                  '${t('medals', store.medals)}',
                              excludeSemantics: true,
                              child: Container(
                                height: 48,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                ),
                                decoration: BoxDecoration(
                                  color: ink,
                                  borderRadius: BorderRadius.circular(24),
                                ),
                                child: Row(
                                  children: [
                                    const LineIcon(
                                      IconKind.star,
                                      size: 18,
                                      color: yellow,
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      '${store.totalStars}',
                                      style: strong.copyWith(color: white),
                                    ),
                                    const SizedBox(width: 12),
                                    const Medal(size: 22, won: true),
                                    const SizedBox(width: 5),
                                    Text(
                                      '${store.medals}',
                                      style: strong.copyWith(color: white),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            RoundIcon(
                              label: t('howto'),
                              icon: IconKind.question,
                              onTap: onHelp,
                            ),
                          ],
                        ),
                      ),
                      Positioned(
                        right: 20,
                        bottom: 18,
                        width: 150,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: AlignmentDirectional.centerStart,
                              child: Text(
                                t('level', level),
                                style: title.copyWith(
                                  fontSize: 25,
                                  color: white,
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              t(
                                'colors',
                                t('d${spec.difficulty.index}'),
                                spec.colors,
                              ),
                              style: body.copyWith(fontSize: 15, color: white),
                            ),
                            const SizedBox(height: 10),
                            Pill(
                              store.saved != null || store.stars.isNotEmpty
                                  ? t('go')
                                  : t('play'),
                              color: coral,
                              onTap:
                                  () => onPlay(
                                    Session(GameMode.livello, level: level),
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
            child: Column(
              children: [
                Tap(
                  label: '${t('daily')}, ${t('streak', streak)}',
                  onTap: () => onPlay(const Session(GameMode.giorno)),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: yellow,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                t('daily'),
                                style: strong.copyWith(fontSize: 18),
                              ),
                            ),
                            Text(
                              t('streak', streak),
                              style: body.copyWith(fontSize: 14),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        EvenRow([
                          for (final (i, d) in _week().map(dayKey).indexed)
                            Container(
                              height: 30,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color:
                                    store.daily.contains(d)
                                        ? ink
                                        : d == today
                                        ? white
                                        : const Color(0xFFFFDD85),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                _weekday(i),
                                style: strong.copyWith(
                                  fontSize: 14,
                                  color: store.daily.contains(d) ? white : ink,
                                ),
                              ),
                            ),
                        ], gap: 6),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                EvenRow([
                  _ModeTile(
                    t('zen'),
                    IconKind.waves,
                    const Color(0xFFBFEBFF),
                    () => onPlay(const Session(GameMode.zen)),
                  ),
                  _ModeTile(
                    t('timed'),
                    IconKind.clock,
                    pink,
                    () => onPlay(const Session(GameMode.tempo)),
                  ),
                  _ModeTile(t('friends'), IconKind.friends, mint, onFriends),
                ]),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ModeTile extends StatelessWidget {
  const _ModeTile(this.name, this.icon, this.color, this.onTap);
  final String name;
  final IconKind icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tap(
    label: name,
    onTap: onTap,
    child: Container(
      height: 84,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          LineIcon(icon),
          FittedBox(fit: BoxFit.scaleDown, child: Text(name, style: strong)),
        ],
      ),
    ),
  );
}

/// Un vaso inclinato che versa in un altro, con lo stile scelto.
class _HeroPainter extends CustomPainter {
  const _HeroPainter(this.look, this.shape);
  final GameTheme look;
  final int shape;

  @override
  void paint(Canvas canvas, Size real) {
    // Disegnato per 440 punti di altezza, poi ridotto allo spazio che c'è.
    final k = real.height / 440;
    canvas.scale(k);
    final s = Size(real.width / k, 440);
    const size = Size(112, 230);
    const angle = -1.12;
    final center = Offset(math.min(s.width - 118, 250), 176);
    canvas.drawCircle(center, 170, Paint()..color = const Color(0x1F000000));
    final mouth =
        center +
        Offset(math.sin(angle), -math.cos(angle)) * (size.height / 2 - 4);
    final cup = Offset(mouth.dx - 6, 0);
    void vessel(Offset c, Size z, double a, List<Layer> layers) {
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(a);
      canvas.translate(-z.width / 2, -z.height / 2);
      VesselPainter(
        shape: shape,
        liquids: look.liquids,
        layers: layers,
        angle: a,
      ).paint(canvas, z);
      canvas.restore();
    }

    const low = Size(104, 176);
    final lowC = Offset(cup.dx, s.height - low.height / 2 - 14);
    vessel(lowC, low, 0, const [Layer(1), Layer(1, amount: .8)]);
    canvas.drawPath(
      Path()
        ..moveTo(mouth.dx, mouth.dy + 6)
        ..quadraticBezierTo(cup.dx, mouth.dy + 10, cup.dx, mouth.dy + 50)
        ..lineTo(cup.dx, s.height - 70),
      Paint()
        ..color = look.liquids[1]
        ..style = PaintingStyle.stroke
        ..strokeWidth = 14
        ..strokeCap = StrokeCap.round,
    );
    vessel(center, size, angle, const [Layer(0), Layer(2), Layer(1)]);
  }

  @override
  bool shouldRepaint(_HeroPainter o) => o.look != look || o.shape != shape;
}

class LevelsScreen extends StatefulWidget {
  const LevelsScreen({super.key, required this.onPlay});
  final ValueChanged<Session> onPlay;

  @override
  State<LevelsScreen> createState() => _LevelsScreenState();
}

class _LevelsScreenState extends State<LevelsScreen> {
  late int _tab = ((store.currentLevel - 1) ~/ levelsPerGroup).clamp(0, 4);

  @override
  Widget build(BuildContext context) {
    final first = _tab * levelsPerGroup + 1;
    return _Page(
      color: const [sky, pink, yellow, mint, Color(0xFFD9CCFF)][_tab],
      children: [
        Text(t('d$_tab'), style: title),
        const SizedBox(height: 6),
        Text(t('gd$_tab'), style: body),
        const SizedBox(height: 16),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final x in Difficulty.values)
              IntrinsicWidth(
                child: Pill(
                  t('d${x.index}'),
                  height: 48,
                  wide: true,
                  selected: x.index == _tab,
                  color: x.index == _tab ? ink : white,
                  onTap: () => setState(() => _tab = x.index),
                ),
              ),
          ],
        ),
        const SizedBox(height: 18),
        for (var n = first; n < first + levelsPerGroup; n += levelsPerMedal)
          _five(n),
      ],
    );
  }

  /// Cinque livelli e la loro medaglia.
  Widget _five(int first) {
    final steps = store.medalSteps(first);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
      decoration: BoxDecoration(
        color: const Color(0x80FFFFFF),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        children: [
          EvenRow([
            for (var n = first; n < first + levelsPerMedal; n++) _level(n),
          ], gap: 8),
          const SizedBox(height: 8),
          Row(
            children: [
              Medal(size: 34, won: steps == levelsPerMedal),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  steps == levelsPerMedal
                      ? t('medalWon')
                      : t('toMedal', steps, levelsPerMedal),
                  style: strong,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _level(int n) {
    final got = store.stars[n];
    final open = store.isOpen(n);
    final now = store.saved?['level'] == n;
    final fill = got != null ? 4 : (now ? 2 : 0);
    return Tap(
      label: [
        t('level', n),
        if (got != null) t('starsOf', got) else if (now) t('playing'),
      ].join(', '),
      onTap:
          open
              ? () => widget.onPlay(Session(GameMode.livello, level: n))
              : null,
      child: Opacity(
        opacity: open ? 1 : .5,
        child: Column(
          children: [
            SizedBox(
              height: 92,
              width: double.infinity,
              child: CustomPaint(
                painter: VesselPainter(
                  shape: 0,
                  liquids: store.look.liquids,
                  layers: List.filled(fill, Layer(const [1, 3, 0, 5, 4][_tab])),
                ),
                child: Align(
                  alignment: const Alignment(0, .2),
                  child:
                      open
                          ? FittedBox(
                            child: Text(
                              '$n',
                              style: title.copyWith(
                                fontSize: 17,
                                color: _tab == 4 && fill == 4 ? white : ink,
                              ),
                            ),
                          )
                          : const LineIcon(IconKind.lock, size: 22),
                ),
              ),
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < 3; i++)
                  LineIcon(
                    IconKind.star,
                    size: 14,
                    color: i < (got ?? 0) ? ink : const Color(0x3315173A),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class StyleScreen extends StatelessWidget {
  const StyleScreen({super.key});

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: white,
    child: ListView(
      padding: EdgeInsets.zero,
      children: [
        ColoredBox(
          color: store.look.ground,
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t('yourStyle'), style: title.copyWith(color: white)),
                  const SizedBox(height: 26),
                  Center(
                    child: SizedBox(
                      width: 300,
                      height: 210,
                      child: EvenRow([
                        for (var i = 0; i < 3; i++)
                          CustomPaint(
                            size: Size.infinite,
                            painter: VesselPainter(
                              shape: store.shape,
                              liquids: store.look.liquids,
                              symbols: store.symbols,
                              layers: [
                                for (var k = 0; k < 4; k++)
                                  Layer(i == 1 ? 1 : (i + k * 3) % 8),
                              ],
                              thumb: i == 1 ? 1 : 0,
                              capped: i == 1,
                            ),
                          ),
                      ], gap: 22),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(t('shape'), style: strong.copyWith(fontSize: 18)),
              const SizedBox(height: 10),
              EvenRow([
                for (var i = 0; i < shapeCount; i++)
                  _choice(
                    t('s$i'),
                    i == store.shape,
                    () {
                      store.shape = i;
                      store.save();
                    },
                    SizedBox(
                      width: 32,
                      height: 68,
                      child: CustomPaint(
                        painter: VesselPainter(
                          shape: i,
                          liquids: store.look.liquids,
                        ),
                      ),
                    ),
                  ),
              ]),
              const SizedBox(height: 20),
              Text(t('palette'), style: strong.copyWith(fontSize: 18)),
              const SizedBox(height: 10),
              EvenRow([
                for (var i = 0; i < themes.length; i++)
                  _choice(
                    t('t$i'),
                    i == store.theme,
                    () {
                      store.theme = i;
                      store.save();
                    },
                    Container(
                      height: 68,
                      decoration: BoxDecoration(
                        color: themes[i].ground,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (var k = 0; k < 3; k++)
                            Container(
                              width: 11,
                              height: 34,
                              margin: const EdgeInsets.symmetric(
                                horizontal: 1.5,
                              ),
                              decoration: BoxDecoration(
                                color: themes[i].liquids[k],
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(3),
                                  bottom: Radius.circular(7),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
              ]),
              const SizedBox(height: 20),
              Text(t('language'), style: strong.copyWith(fontSize: 18)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var i = 0; i < languages.length; i++)
                    IntrinsicWidth(
                      child: Pill(
                        languageNames[i],
                        height: 48,
                        wide: true,
                        selected: i == language,
                        color: i == language ? ink : cloud,
                        onTap: () {
                          store.lang = languages[i];
                          store.applyLanguage();
                          store.save();
                        },
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              _toggle(t('symbols'), store.symbols, (v) => store.symbols = v),
              _toggle(t('sound'), store.sound, (v) => store.sound = v),
              _toggle(
                t('vibration'),
                store.vibration,
                (v) => store.vibration = v,
              ),
              const SizedBox(height: 14),
              Pill(
                switch (updater.step) {
                  UpdateStep.checking => t('checking'),
                  UpdateStep.latest => t('latest'),
                  UpdateStep.offline => t('offline'),
                  _ => t('update'),
                },
                color: cloud,
                onTap: () => updater.check(manual: true),
              ),
              const SizedBox(height: 8),
              Center(
                child: Text(
                  t('version', appBuild),
                  style: body.copyWith(fontSize: 14),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _choice(String name, bool on, VoidCallback onTap, Widget child) => Tap(
    label: name,
    selected: on,
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.fromLTRB(6, 10, 6, 8),
      decoration: BoxDecoration(
        color: on ? yellow : cloud,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          child,
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(name, style: strong.copyWith(fontSize: 14)),
          ),
        ],
      ),
    ),
  );

  Widget _toggle(String name, bool on, ValueChanged<bool> set) => Semantics(
    toggled: on,
    label: name,
    excludeSemantics: true,
    onTap: () {
      set(!on);
      store.save();
    },
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        set(!on);
        store.save();
        Feel.tick();
      },
      child: SizedBox(
        height: 52,
        child: Row(
          children: [
            Expanded(child: Text(name, style: strong)),
            Container(
              width: 56,
              height: 32,
              padding: const EdgeInsets.all(4),
              alignment:
                  on
                      ? AlignmentDirectional.centerEnd
                      : AlignmentDirectional.centerStart,
              decoration: BoxDecoration(
                color: on ? ink : const Color(0xFFB4B5C4),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: on ? yellow : white,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final week = [for (final d in _week()) store.days[dayKey(d)] ?? 0];
    final total = week.fold(0, (a, b) => a + b);
    final top = math.max(4, week.fold(0, math.max));
    final streak = store.streak;
    return _Page(
      color: coral,
      children: [
        Text(t('week'), style: title),
        const SizedBox(height: 6),
        Text(t('weekSum', total), style: body.copyWith(fontSize: 17)),
        const SizedBox(height: 28),
        EvenRow([
          for (var i = 0; i < 7; i++)
            Column(
              children: [
                Text('${week[i]}', style: title.copyWith(fontSize: 16)),
                const SizedBox(height: 6),
                SizedBox(
                  height: 170,
                  width: 44,
                  child: CustomPaint(
                    painter: VesselPainter(
                      shape: 0,
                      liquids: store.look.liquids,
                      layers: [
                        if (week[i] > 0) Layer(1, amount: 4 * week[i] / top),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(_weekday(i), style: body),
              ],
            ),
        ], gap: 8),
        const SizedBox(height: 26),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: white,
            borderRadius: BorderRadius.circular(28),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              EvenRow([
                _number('${store.stars.length}', t('nLevels')),
                _number('${store.totalStars}', t('nStars')),
                _number('${store.medals}', t('nMedals')),
              ]),
              const SizedBox(height: 20),
              Text(t('goals'), style: strong.copyWith(fontSize: 18)),
              const SizedBox(height: 10),
              _goal(t('gNoAid'), store.noAid, 50, mint),
              _goal(t('gAll'), store.stars.length, levelCount, yellow),
              _goal(t('gStreak'), streak, 7, pink),
              Text('${t('gTimed')}: ${store.bestTimed}', style: body),
            ],
          ),
        ),
      ],
    );
  }

  Widget _number(String n, String label) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(n, style: title.copyWith(fontSize: 25)),
      Text(label, style: body.copyWith(fontSize: 14)),
    ],
  );

  Widget _goal(String name, int value, int goal, Color color) {
    final v = math.min(value, goal);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: ColoredBox(
          color: cloud,
          child: Stack(
            children: [
              Positioned.fill(
                child: FractionallySizedBox(
                  alignment: AlignmentDirectional.centerStart,
                  widthFactor: v / goal,
                  child: ColoredBox(color: color),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(child: Text(name, style: strong)),
                    Text(t('of', v, goal), style: body.copyWith(fontSize: 15)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class FriendsScreen extends StatefulWidget {
  const FriendsScreen({super.key, required this.onPlay, required this.onExit});
  final ValueChanged<Session> onPlay;
  final VoidCallback onExit;

  @override
  State<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends State<FriendsScreen> {
  String _typed = '';
  String? _error;

  void _set(String s) => setState(() {
    _typed = s.length > 8 ? s.substring(0, 8) : s;
    _error = null;
  });

  Future<void> _paste() async {
    final raw = (await Clipboard.getData(Clipboard.kTextPlain))?.text ?? '';
    if (!mounted) return;
    final code = FriendCode.parse(raw);
    if (code == null) {
      setState(() => _error = t('badPaste'));
    } else {
      _set(code.toString().replaceAll('-', ''));
    }
  }

  void _play() {
    final code = FriendCode.parse(_typed);
    if (code == null) {
      setState(() => _error = t('badCode'));
      return;
    }
    widget.onPlay(Session(GameMode.amici, code: code));
  }

  @override
  Widget build(BuildContext context) {
    final shown = _typed.padRight(8, '·');
    return _Page(
      color: mint,
      children: [
        Row(
          children: [
            RoundIcon(
              label: t('back'),
              icon: IconKind.back,
              onTap: widget.onExit,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(t('friends'), style: title.copyWith(fontSize: 26)),
            ),
          ],
        ),
        const SizedBox(height: 22),
        Text(t('launch'), style: strong.copyWith(fontSize: 18)),
        const SizedBox(height: 4),
        Text(t('launchText'), style: body),
        const SizedBox(height: 12),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final d in Difficulty.values)
              IntrinsicWidth(
                child: Pill(
                  t('d${d.index}'),
                  height: 48,
                  wide: true,
                  onTap:
                      () => widget.onPlay(
                        Session(
                          GameMode.amici,
                          code: FriendCode(
                            d,
                            math.Random().nextInt(FriendCode.maxSeed),
                          ),
                        ),
                      ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 26),
        Text(t('haveCode'), style: strong.copyWith(fontSize: 18)),
        const SizedBox(height: 10),
        Semantics(
          label: t('code', _typed),
          excludeSemantics: true,
          child: Container(
            height: 64,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '${shown.substring(0, 4)}-${shown.substring(4)}',
              style: title.copyWith(fontSize: 24, letterSpacing: 2),
            ),
          ),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(_error!, style: strong),
          ),
        const SizedBox(height: 10),
        GridView.count(
          crossAxisCount: 8,
          mainAxisSpacing: 6,
          crossAxisSpacing: 6,
          childAspectRatio: .82,
          padding: EdgeInsets.zero,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            for (final ch in FriendCode.alphabet.split(''))
              Tap(
                label: ch,
                onTap: () => _set(_typed + ch),
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: white,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(ch, style: strong.copyWith(fontSize: 18)),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        EvenRow([
          Pill(
            t('del'),
            color: white,
            onTap:
                _typed.isEmpty
                    ? null
                    : () => _set(_typed.substring(0, _typed.length - 1)),
          ),
          Pill(t('paste'), color: white, onTap: _paste),
          Pill(t('play'), onTap: _play),
        ]),
      ],
    );
  }
}
