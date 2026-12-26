import 'dart:convert';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'engine.dart';
import 'i18n.dart';
import 'theme.dart';

final store = Store();

String dayKey(DateTime d) =>
    '${d.year}-${'${d.month}'.padLeft(2, '0')}-${'${d.day}'.padLeft(2, '0')}';

/// Progressi e preferenze, salvati solo sul telefono.
class Store extends ChangeNotifier {
  SharedPreferences? _prefs;

  Map<int, int> stars = {};
  Map<String, int> days = {};
  Set<String> daily = {};
  int noAid = 0;
  int bestTimed = 0;
  int zenSeed = 1;
  int skippedBuild = 0;

  /// Lingua scelta; null = quella del telefono.
  String? lang;
  int shape = 0;
  int theme = 0;
  bool symbols = true;
  bool sound = true;
  bool vibration = true;
  Map<String, dynamic>? saved;

  void applyLanguage() =>
      language = languageOf(
        lang ?? WidgetsBinding.instance.platformDispatcher.locale.languageCode,
      );

  /// Livelli finiti nel gruppo di 5 che contiene [level].
  int medalSteps(int level) {
    final first = (level - 1) ~/ levelsPerMedal * levelsPerMedal + 1;
    var n = 0;
    for (var i = first; i < first + levelsPerMedal; i++) {
      if (stars.containsKey(i)) n++;
    }
    return n;
  }

  int get medals {
    var n = 0;
    for (var l = 1; l <= levelCount; l += levelsPerMedal) {
      if (medalSteps(l) == levelsPerMedal) n++;
    }
    return n;
  }

  GameTheme get look => themes[theme];

  Future<void> load() async {
    try {
      _prefs = await SharedPreferences.getInstance();
      final raw = _prefs!.getString('goccialu');
      if (raw == null) return;
      final m = jsonDecode(raw) as Map<String, dynamic>;
      stars = (m['stars'] as Map).map(
        (k, v) => MapEntry(int.parse('$k'), v as int),
      );
      days = (m['days'] as Map).map((k, v) => MapEntry('$k', v as int));
      daily = {...(m['daily'] as List).cast<String>()};
      noAid = m['noAid'] as int;
      bestTimed = m['bestTimed'] as int;
      zenSeed = m['zenSeed'] as int;
      shape = (m['shape'] as int).clamp(0, 3);
      theme = (m['theme'] as int).clamp(0, themes.length - 1);
      symbols = m['symbols'] as bool;
      sound = m['sound'] as bool;
      vibration = m['vibration'] as bool;
      skippedBuild = m['skippedBuild'] as int? ?? 0;
      lang = m['lang'] as String?;
      saved = m['saved'] as Map<String, dynamic>?;
    } catch (e) {
      debugPrint('Salvataggio non leggibile: $e');
    }
  }

  void save() {
    notifyListeners();
    _prefs?.setString(
      'goccialu',
      jsonEncode({
        'stars': stars.map((k, v) => MapEntry('$k', v)),
        'days': days,
        'daily': daily.toList(),
        'noAid': noAid,
        'bestTimed': bestTimed,
        'zenSeed': zenSeed,
        'skippedBuild': skippedBuild,
        'lang': lang,
        'shape': shape,
        'theme': theme,
        'symbols': symbols,
        'sound': sound,
        'vibration': vibration,
        'saved': saved,
      }),
    );
  }

  int get totalStars => stars.values.fold(0, (a, b) => a + b);

  /// Il primo di ogni gruppo è sempre aperto.
  bool isOpen(int level) =>
      level % levelsPerGroup == 1 ||
      stars.containsKey(level) ||
      stars.containsKey(level - 1);

  int get currentLevel {
    final s = saved?['level'];
    if (s is int) return s;
    for (var n = 1; n <= levelCount; n++) {
      if (!stars.containsKey(n)) return n;
    }
    return levelCount;
  }

  /// Sfide del giorno di fila, contando oggi o, se manca, da ieri.
  int get streak {
    final now = DateTime.now();
    var n = 0;
    var back = daily.contains(dayKey(now)) ? 0 : 1;
    while (daily.contains(
      dayKey(DateTime(now.year, now.month, now.day - back)),
    )) {
      n++;
      back++;
    }
    return n;
  }

  void recordWin({
    int? level,
    bool isDaily = false,
    required int gained,
    required bool clean,
  }) {
    final today = dayKey(DateTime.now());
    days[today] = (days[today] ?? 0) + 1;
    if (clean) noAid++;
    if (isDaily) daily.add(today);
    if (level != null) {
      if (gained > (stars[level] ?? 0)) stars[level] = gained;
      saved = null;
    }
    save();
  }
}

enum Sfx { tocco, travaso, pieno, vittoria, magico }

/// Suoni e vibrazione. Un errore audio non deve mai fermare il gioco.
class Feel {
  static final Map<Sfx, AudioPlayer> _players = {};

  static Future<void> init() async {
    try {
      await AudioPlayer.global.setAudioContext(
        AudioContextConfig(
          focus: AudioContextConfigFocus.mixWithOthers,
        ).build(),
      );
    } catch (e) {
      debugPrint('Audio: $e');
    }
  }

  static Future<void> play(Sfx s) async {
    if (!store.sound) return;
    try {
      final p = _players[s] ??= AudioPlayer();
      await p.stop();
      await p.play(AssetSource('audio/${s.name}.wav'));
    } catch (e) {
      debugPrint('Audio: $e');
    }
  }

  static void tick() {
    if (store.vibration) HapticFeedback.selectionClick();
  }

  /// Tre colpi: è la vibrazione della bottiglia piena.
  static Future<void> buzz() async {
    for (var i = 0; i < 3; i++) {
      if (!store.vibration) return;
      HapticFeedback.heavyImpact();
      await Future<void>.delayed(const Duration(milliseconds: 110));
    }
  }
}
