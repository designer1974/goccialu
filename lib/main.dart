import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'game_screen.dart';
import 'i18n.dart';
import 'screens.dart';
import 'store.dart';
import 'theme.dart';
import 'ui.dart';
import 'update.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    for (final f in ['Unbounded', 'Figtree']) {
      yield LicenseEntryWithLineBreaks([
        f,
      ], await rootBundle.loadString('assets/fonts/LICENSE-$f.txt'));
    }
  });
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await store.load();
  store.applyLanguage();
  await Feel.init();
  runApp(const GoccialuApp());
  unawaited(updater.check());
}

class GoccialuApp extends StatelessWidget {
  const GoccialuApp({super.key});

  @override
  Widget build(BuildContext context) => WidgetsApp(
    title: 'Goccialù',
    color: ink,
    debugShowCheckedModeBanner: false,
    textStyle: body.copyWith(color: ink),
    pageRouteBuilder:
        <T>(RouteSettings settings, WidgetBuilder builder) =>
            PageRouteBuilder<T>(
              settings: settings,
              pageBuilder: (context, _, _) => builder(context),
            ),
    home: const Shell(),
  );
}

enum _View { gioca, livelli, stile, progressi, amici, partita, aiuto }

/// Tiene insieme le schede, la partita e il tasto Indietro.
class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  _View _view = _View.gioca;
  Session? _session;
  int _round = 0;

  void _go(_View v) => setState(() => _view = v);

  void _play(Session s) => setState(() {
    _session = s;
    _round++;
    _view = _View.partita;
  });

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: _view == _View.gioca,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) _go(_View.gioca);
    },
    child: MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.25,
      child: ListenableBuilder(
        listenable: Listenable.merge([store, updater]),
        builder: (context, _) {
          final dark =
              _view == _View.gioca ||
              _view == _View.stile ||
              _view == _View.partita;
          return AnnotatedRegion<SystemUiOverlayStyle>(
            value:
                dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
            child: Directionality(
              textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
              child: Stack(
                children: [
                  Column(
                    children: [
                      Expanded(child: _body()),
                      if (_view.index < 4) _nav(context),
                    ],
                  ),
                  // Mai durante una partita.
                  if (updater.open && _view.index < 4)
                    const Positioned.fill(child: _LiveUpdate()),
                ],
              ),
            ),
          );
        },
      ),
    ),
  );

  Widget _body() => switch (_view) {
    _View.gioca => HomeScreen(
      onPlay: _play,
      onFriends: () => _go(_View.amici),
      onHelp: () => _go(_View.aiuto),
    ),
    _View.livelli => LevelsScreen(onPlay: _play),
    // Senza const: devono ridisegnarsi quando cambiano le preferenze.
    // ignore: prefer_const_constructors
    _View.stile => StyleScreen(),
    // ignore: prefer_const_constructors
    _View.progressi => ProgressScreen(),
    _View.amici => FriendsScreen(onPlay: _play, onExit: () => _go(_View.gioca)),
    _View.aiuto => HelpSheet(onClose: () => _go(_View.gioca)),
    _View.partita => GameScreen(
      key: ValueKey(_round),
      session: _session!,
      onPlay: _play,
      onExit: () => _go(_View.gioca),
    ),
  };

  Widget _nav(BuildContext context) => ColoredBox(
    color: white,
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
        child: EvenRow([
          for (final v in _View.values.take(4))
            Pill(
              t(const ['play', 'levels', 'style', 'progress'][v.index]),
              height: 48,
              selected: v == _view,
              color: v == _view ? ink : white,
              onTap: () => _go(v),
            ),
        ], gap: 4),
      ),
    ),
  );
}

class _LiveUpdate extends StatelessWidget {
  const _LiveUpdate();

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: updater,
    builder:
        (_, _) =>
            updater.open
                // ignore: prefer_const_constructors
                ? UpdateSheet()
                : const SizedBox.shrink(),
  );
}
