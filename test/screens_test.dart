// Apre ogni schermata in tutte le lingue: un testo che non ci sta fa fallire il test.
// Con --update-goldens salva anche le foto in test/foto/.
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:goccialu/game_screen.dart';
import 'package:goccialu/i18n.dart';
import 'package:goccialu/levels.dart';
import 'package:goccialu/engine.dart';
import 'package:goccialu/main.dart';
import 'package:goccialu/store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() async {
    for (final (family, files) in [
      ('Unbounded', ['Unbounded-Bold']),
      ('Figtree', ['Figtree-Medium', 'Figtree-Bold']),
    ]) {
      final l = FontLoader(family);
      for (final f in files) {
        l.addFont(rootBundle.load('assets/fonts/$f.ttf'));
      }
      await l.load();
    }
  });

  for (final (lang, size) in [
    (0, const Size(360, 740)),
    (1, const Size(360, 640)),
    (2, const Size(411, 850)),
    (3, const Size(360, 740)),
    (4, const Size(320, 600)),
  ]) {
    testWidgets('schermate in ${languages[lang]}', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = size * 2;
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      store
        ..sound = false
        ..vibration = false
        ..saved = null
        ..lang = languages[lang]
        ..stars = {for (var n = 1; n <= 54; n++) n: 1 + n % 3}
        ..applyLanguage();

      Future<void> photo(String name) async {
        await tester.pump(const Duration(milliseconds: 1500));
        expect(tester.takeException(), isNull, reason: name);
        if (autoUpdateGoldenFiles) {
          await expectLater(
            find.byType(Shell),
            matchesGoldenFile('foto/${languages[lang]}_$name.png'),
          );
        }
      }

      await tester.pumpWidget(const GoccialuApp());
      await photo('1_home');
      await tester.tap(find.text(t('levels')));
      await photo('2_livelli');
      await tester.tap(find.text(t('style')));
      await photo('3_stile');
      await tester.tap(find.text(t('progress')));
      await photo('4_progressi');
      await tester.tap(find.text(t('play')));
      await tester.pump();
      await tester.tap(find.bySemanticsLabel(t('howto')));
      await photo('5_aiuto');
      await tester.tap(find.text(t('gotIt')));
      await tester.pump();
      await tester.tap(find.text(t('friends')));
      await photo('6_amici');
      await tester.tap(find.bySemanticsLabel(t('back')));
      await tester.pump();

      // Livello 55: colori nascosti o lucchetto, poi si risolve fino alla medaglia.
      await tester.tap(find.text(t('go')));
      await photo('7_gioco');
      await tester.tap(find.text(t('magicBtn')));
      await photo('8_magico');
      await tester.tap(find.text(t('undo')));
      await tester.pump();
      var b = Board.decode(levelData[54].$1);
      Future<void> tapVessel(int i) async {
        await tester.tap(
          find.descendant(
            of: find.byType(BoardView),
            matching: find.byKey(ValueKey(i)),
          ),
        );
        await tester.pump();
      }

      final path = solve(b).moves!;
      for (final (k, (i, j)) in path.indexed) {
        await tapVessel(i);
        await tapVessel(j);
        if (k == path.length ~/ 2) {
          await tester.pump(const Duration(milliseconds: 310));
          expect(tester.takeException(), isNull);
        }
        await tester.pump(const Duration(milliseconds: 700));
        if (k == path.length - 3) await photo('9_quasi');
      }
      await tester.pump(const Duration(milliseconds: 1200));
      await photo('10_medaglia');
      expect(find.text(t('medalWon')), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 2));
    });
  }
}
