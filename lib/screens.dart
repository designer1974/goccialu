import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'engine.dart';
import 'game_screen.dart';
import 'store.dart';
import 'theme.dart';
import 'ui.dart';
import 'update.dart';
import 'vessel.dart';

const _weekdays = ['L', 'M', 'M', 'G', 'V', 'S', 'D'];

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

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.onPlay, required this.onFriends});
  final ValueChanged<Session> onPlay;
  final VoidCallback onFriends;

  @override
  Widget build(BuildContext context) {
    final level = store.currentLevel;
    final spec = LevelSpec.level(level);
    final today = DateTime.now();
    final streak = store.streak;
    return ColoredBox(
      color: white,
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          ColoredBox(
            color: store.look.ground,
            child: SafeArea(
              bottom: false,
              child: SizedBox(
                height: 440,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _HeroPainter(store.look, store.shape),
                      ),
                    ),
                    Positioned(
                      left: 20,
                      right: 20,
                      top: 14,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Goccialù',
                            style: title.copyWith(fontSize: 19, color: white),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: ink,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              children: [
                                const LineIcon(
                                  IconKind.star,
                                  size: 17,
                                  color: yellow,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  '${store.totalStars} stelle',
                                  style: strong.copyWith(
                                    fontSize: 15,
                                    color: white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Positioned(
                      right: 20,
                      bottom: 20,
                      width: 150,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Livello $level',
                            style: title.copyWith(fontSize: 25, color: white),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${spec.difficulty.label}, ${spec.colors} colori',
                            style: body.copyWith(fontSize: 15, color: white),
                          ),
                          const SizedBox(height: 12),
                          Pill(
                            store.saved != null || store.stars.isNotEmpty
                                ? 'Continua'
                                : 'Gioca',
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
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
            child: Column(
              children: [
                Tap(
                  label: 'Sfida del giorno, $streak giorni di fila',
                  onTap: () => onPlay(const Session(GameMode.giorno)),
                  child: Container(
                    padding: const EdgeInsets.all(16),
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
                                'Sfida del giorno',
                                style: strong.copyWith(fontSize: 18),
                              ),
                            ),
                            Text(
                              streak == 1
                                  ? '1 giorno'
                                  : '$streak giorni di fila',
                              style: body.copyWith(fontSize: 14),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        EvenRow([
                          for (final (i, d) in _week().indexed)
                            Container(
                              height: 32,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color:
                                    store.daily.contains(dayKey(d))
                                        ? ink
                                        : dayKey(d) == dayKey(today)
                                        ? white
                                        : const Color(0xFFFFDD85),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                _weekdays[i],
                                style: strong.copyWith(
                                  fontSize: 14,
                                  color:
                                      store.daily.contains(dayKey(d))
                                          ? white
                                          : ink,
                                ),
                              ),
                            ),
                        ], gap: 6),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                EvenRow([
                  _ModeTile(
                    'Zen',
                    IconKind.waves,
                    const Color(0xFFBFEBFF),
                    () => onPlay(const Session(GameMode.zen)),
                  ),
                  _ModeTile(
                    'A tempo',
                    IconKind.clock,
                    pink,
                    () => onPlay(const Session(GameMode.tempo)),
                  ),
                  _ModeTile('Con amici', IconKind.friends, mint, onFriends),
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
      height: 96,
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
  void paint(Canvas canvas, Size s) {
    const size = Size(112, 230);
    const angle = -1.12;
    final center = Offset(s.width - 118, 160);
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
  late int _tab = ((store.currentLevel - 1) ~/ 10).clamp(0, 3);

  @override
  Widget build(BuildContext context) {
    final d = Difficulty.values[_tab];
    return _Page(
      color: const [sky, pink, yellow, mint][_tab],
      children: [
        Text(d.label, style: title),
        const SizedBox(height: 6),
        Text(
          const [
            'Da 2 a 4 colori, per iniziare',
            '4 e 5 colori, primi incastri',
            '6 colori, con il contenitore magico',
            '8 colori nascosti, vedi solo la cima',
          ][_tab],
          style: body,
        ),
        const SizedBox(height: 18),
        EvenRow([
          for (final x in Difficulty.values)
            Pill(
              x.label,
              height: 48,
              selected: x == d,
              color: x == d ? ink : white,
              onTap: () => setState(() => _tab = x.index),
            ),
        ], gap: 6),
        const SizedBox(height: 26),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 14,
          runSpacing: 20,
          children: [
            for (var n = _tab * 10 + 1; n <= _tab * 10 + 10; n++) _level(n),
          ],
        ),
      ],
    );
  }

  Widget _level(int n) {
    final got = store.stars[n];
    final open = store.isOpen(n);
    final now = store.saved?['level'] == n;
    final sub =
        got != null
            ? (got == 1 ? '1 stella' : '$got stelle')
            : now
            ? 'In corso'
            : open
            ? 'Aperto'
            : 'Chiuso';
    final fill = got != null ? 4 : (now ? 2 : 0);
    return Tap(
      label: 'Livello $n, $sub',
      onTap:
          open
              ? () => widget.onPlay(Session(GameMode.livello, level: n))
              : null,
      child: Opacity(
        opacity: open ? 1 : .55,
        child: SizedBox(
          width: 72,
          child: Column(
            children: [
              SizedBox(
                width: 72,
                height: 124,
                child: CustomPaint(
                  painter: VesselPainter(
                    shape: 0,
                    liquids: store.look.liquids,
                    layers: List.filled(fill, Layer(const [1, 3, 0, 5][_tab])),
                  ),
                  child: Center(
                    child: Text('$n', style: title.copyWith(fontSize: 20)),
                  ),
                ),
              ),
              const SizedBox(height: 5),
              Text(sub, style: body.copyWith(fontSize: 14)),
            ],
          ),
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
                  Text('Il tuo stile', style: title.copyWith(color: white)),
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
              Text('Vaso', style: strong.copyWith(fontSize: 18)),
              const SizedBox(height: 10),
              EvenRow([
                for (var i = 0; i < shapeNames.length; i++)
                  _choice(
                    shapeNames[i],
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
              Text('Colori', style: strong.copyWith(fontSize: 18)),
              const SizedBox(height: 10),
              EvenRow([
                for (var i = 0; i < themes.length; i++)
                  _choice(
                    themes[i].name,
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
                              width: 13,
                              height: 34,
                              margin: const EdgeInsets.symmetric(horizontal: 2),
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
              _toggle(
                'Simboli sui colori',
                store.symbols,
                (v) => store.symbols = v,
              ),
              _toggle('Suoni', store.sound, (v) => store.sound = v),
              _toggle(
                'Vibrazione',
                store.vibration,
                (v) => store.vibration = v,
              ),
              const SizedBox(height: 14),
              Pill(
                switch (updater.step) {
                  UpdateStep.checking => 'Cerco aggiornamenti…',
                  UpdateStep.latest => 'Hai già l’ultima versione',
                  UpdateStep.offline => 'Senza internet, riprova',
                  _ => 'Cerca aggiornamenti',
                },
                color: cloud,
                onTap: () => updater.check(manual: true),
              ),
              const SizedBox(height: 8),
              Center(
                child: Text(
                  appBuild == 0 ? 'Versione di prova' : 'Versione $appBuild',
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
              alignment: on ? Alignment.centerRight : Alignment.centerLeft,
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
        Text('Questa settimana', style: title),
        const SizedBox(height: 6),
        Text(
          total == 1 ? '1 livello risolto' : '$total livelli risolti',
          style: body.copyWith(fontSize: 17),
        ),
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
                Text(_weekdays[i], style: body),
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
                _number('${store.stars.length}', 'livelli finiti'),
                _number('${store.totalStars}', 'stelle'),
                _number('${store.bestTimed}', 'record a tempo'),
              ]),
              const SizedBox(height: 20),
              Text('Traguardi', style: strong.copyWith(fontSize: 18)),
              const SizedBox(height: 10),
              _goal('Senza aiuti', store.noAid, 10, mint),
              _goal('Tutti i livelli', store.stars.length, 40, yellow),
              _goal('Una settimana di fila', streak, 7, pink),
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
                  alignment: Alignment.centerLeft,
                  widthFactor: v / goal,
                  child: ColoredBox(color: color),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(child: Text(name, style: strong)),
                    Text('$v di $goal', style: body.copyWith(fontSize: 15)),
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
      setState(() => _error = 'Negli appunti non c’è un codice valido');
    } else {
      _set(code.toString().replaceAll('-', ''));
    }
  }

  void _play() {
    final code = FriendCode.parse(_typed);
    if (code == null) {
      setState(() => _error = 'Il codice ha 8 caratteri, controllalo');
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
              label: 'Indietro',
              icon: IconKind.back,
              onTap: widget.onExit,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text('Con amici', style: title.copyWith(fontSize: 26)),
            ),
          ],
        ),
        const SizedBox(height: 22),
        Text('Lancia una sfida', style: strong.copyWith(fontSize: 18)),
        const SizedBox(height: 4),
        const Text(
          'Gioca, poi copia il codice: chi lo usa trova lo stesso livello '
          'e le tue mosse da battere.',
          style: body,
        ),
        const SizedBox(height: 12),
        EvenRow([
          for (final d in Difficulty.values)
            Pill(
              d.label,
              height: 48,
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
        ], gap: 6),
        const SizedBox(height: 26),
        Text('Ho un codice', style: strong.copyWith(fontSize: 18)),
        const SizedBox(height: 10),
        Semantics(
          label: _typed.isEmpty ? 'Codice vuoto' : 'Codice $_typed',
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
            'Cancella',
            color: white,
            onTap:
                _typed.isEmpty
                    ? null
                    : () => _set(_typed.substring(0, _typed.length - 1)),
          ),
          Pill('Incolla', color: white, onTap: _paste),
          Pill('Gioca', onTap: _play),
        ]),
      ],
    );
  }
}
