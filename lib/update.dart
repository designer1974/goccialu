import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'store.dart';
import 'theme.dart';
import 'ui.dart';

const _repo = 'designer1974/goccialu';
const _apk = 'Goccialu.apk';
const _channel = MethodChannel('goccialu/update');

/// Numero della versione, messo da GitHub. 0 = versione di prova dal computer.
const appBuild = int.fromEnvironment('BUILD');

typedef Release = ({int build, Uri url, int size});

/// Legge le pubblicazioni di GitHub e sceglie la più nuova di [current].
Release? newestRelease(Object? json, int current) {
  if (json is! List) return null;
  Release? best;
  for (final r in json) {
    if (r is! Map || r['draft'] == true) continue;
    final tag = '${r['tag_name']}';
    if (!tag.startsWith('build-')) continue;
    final n = int.tryParse(tag.substring(6)) ?? 0;
    if (n <= (best?.build ?? current)) continue;
    final assets = r['assets'];
    if (assets is! List) continue;
    for (final a in assets) {
      if (a is! Map || a['name'] != _apk) continue;
      final url = Uri.tryParse('${a['browser_download_url']}');
      final size = a['size'];
      if (url == null || url.scheme != 'https' || size is! int) continue;
      best = (build: n, url: url, size: size);
    }
  }
  return best;
}

enum UpdateStep {
  none,
  checking,
  latest,
  offline,
  ready,
  loading,
  installing,
  failed,
}

final updater = Updater();

class Updater extends ChangeNotifier {
  UpdateStep step = UpdateStep.none;
  Release? found;
  double progress = 0;
  String message = '';
  bool open = false;
  Timer? _watch;

  void _set(UpdateStep s, [String text = '']) {
    step = s;
    message = text;
    notifyListeners();
  }

  /// All'avvio è silenziosa; con [manual] risponde sempre.
  Future<void> check({bool manual = false}) async {
    if (!Platform.isAndroid || appBuild == 0) {
      if (manual) _set(UpdateStep.latest);
      return;
    }
    if (step == UpdateStep.checking ||
        step == UpdateStep.loading ||
        step == UpdateStep.installing) {
      return;
    }
    _set(UpdateStep.checking);
    final client =
        HttpClient()..connectionTimeout = const Duration(seconds: 15);
    try {
      final req = await client.getUrl(
        Uri.https('api.github.com', '/repos/$_repo/releases', {
          'per_page': '10',
        }),
      );
      req.headers
        ..set(HttpHeaders.userAgentHeader, 'Goccialu')
        ..set(HttpHeaders.acceptHeader, 'application/vnd.github+json');
      final res = await req.close().timeout(const Duration(seconds: 20));
      if (res.statusCode != 200) throw HttpException('${res.statusCode}');
      final text = await utf8
          .decodeStream(res)
          .timeout(const Duration(seconds: 20));
      found = newestRelease(jsonDecode(text), appBuild);
      if (found == null) {
        _set(manual ? UpdateStep.latest : UpdateStep.none);
      } else {
        open = manual || store.skippedBuild != found!.build;
        _set(UpdateStep.ready);
      }
    } catch (e) {
      debugPrint('Aggiornamento: $e');
      _set(manual ? UpdateStep.offline : UpdateStep.none);
    } finally {
      client.close(force: true);
    }
  }

  Future<void> download() async {
    final r = found;
    if (r == null || step == UpdateStep.loading) return;
    progress = 0;
    _set(UpdateStep.loading);
    final client =
        HttpClient()..connectionTimeout = const Duration(seconds: 20);
    try {
      final dir = await _channel.invokeMethod<String>('cacheDir');
      final file = File('$dir/Goccialu-${r.build}.apk');
      if (!file.existsSync() || file.lengthSync() != r.size) {
        final res = await (await client.getUrl(
          r.url,
        )).close().timeout(const Duration(seconds: 30));
        if (res.statusCode != 200) throw HttpException('${res.statusCode}');
        final sink = file.openWrite();
        var got = 0;
        try {
          await for (final chunk in res.timeout(const Duration(seconds: 30))) {
            sink.add(chunk);
            got += chunk.length;
            final p = got / r.size;
            if (p - progress > .01) {
              progress = p;
              notifyListeners();
            }
          }
        } finally {
          await sink.close();
        }
        if (got != r.size) throw const HttpException('file incompleto');
      }
      await _install(file);
    } catch (e) {
      debugPrint('Aggiornamento: $e');
      _set(
        UpdateStep.failed,
        'Download non riuscito. Controlla internet e riprova.',
      );
    } finally {
      client.close(force: true);
    }
  }

  Future<void> _install(File file) async {
    _set(UpdateStep.installing);
    final r = await _channel.invokeMethod<String>('installApk', {
      'path': file.path,
    });
    if (r != 'ok') {
      _set(UpdateStep.failed, 'Installazione non avviata. Riprova.');
      return;
    }
    _watch?.cancel();
    _watch = Timer.periodic(const Duration(seconds: 1), (t) async {
      int? s;
      try {
        s = await _channel.invokeMethod<int>('installStatus');
      } catch (_) {
        return;
      }
      // -100 attesa, -1 conferma aperta, 0 fatto (l'app si riavvia)
      if (s == null || s == -100 || s == -1 || s == 0) return;
      if (!t.isActive) return;
      t.cancel();
      _set(UpdateStep.failed, switch (s) {
        3 => 'Installazione annullata. Tocca Riprova e poi Installa.',
        2 => 'Il telefono ha bloccato l’installazione. Controlla i permessi.',
        4 || 5 || 7 => 'Questa versione non può sostituire quella installata.',
        6 => 'Spazio insufficiente sul telefono.',
        _ => 'Installazione non riuscita. Riprova.',
      });
    });
  }

  void later() {
    _watch?.cancel();
    open = false;
    if (found != null) store.skippedBuild = found!.build;
    store.save();
    _set(UpdateStep.none);
  }
}

/// Finestra "Nuova versione", sopra la schermata.
class UpdateSheet extends StatelessWidget {
  const UpdateSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final u = updater;
    final r = u.found!;
    final mb = (r.size / 1048576).toStringAsFixed(1).replaceAll('.', ',');
    final loading = u.step == UpdateStep.loading;
    final installing = u.step == UpdateStep.installing;
    return ColoredBox(
      color: const Color(0xB315173A),
      child: SafeArea(
        child: Align(
          alignment: Alignment.bottomCenter,
          child: Container(
            margin: const EdgeInsets.all(12),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: white,
              borderRadius: BorderRadius.circular(28),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Nuova versione', style: title.copyWith(fontSize: 24)),
                const SizedBox(height: 8),
                Text(switch (u.step) {
                  UpdateStep.loading =>
                    'Scarico… ${(u.progress * 100).clamp(0, 100).round()}%',
                  UpdateStep.installing =>
                    'Tocca Installa nella finestra di Android. '
                        'I tuoi progressi restano.',
                  UpdateStep.failed => u.message,
                  _ => 'Goccialù ${r.build}, $mb MB. I tuoi progressi restano.',
                }, style: body),
                const SizedBox(height: 16),
                if (loading)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: SizedBox(
                      height: 16,
                      child: Stack(
                        children: [
                          const Positioned.fill(
                            child: ColoredBox(color: cloud),
                          ),
                          Positioned.fill(
                            child: FractionallySizedBox(
                              alignment: Alignment.centerLeft,
                              widthFactor: u.progress.clamp(0.0, 1.0),
                              child: const ColoredBox(color: yellow),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else ...[
                  Pill(
                    installing
                        ? 'Installa di nuovo'
                        : u.step == UpdateStep.failed
                        ? 'Riprova'
                        : 'Aggiorna ora',
                    color: coral,
                    onTap: u.download,
                  ),
                  const SizedBox(height: 8),
                  Pill('Più tardi', color: white, onTap: u.later),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
