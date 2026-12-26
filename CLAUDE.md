# Regole del progetto

- Ogni testo dell'app va in `lib/i18n.dart` nelle 5 lingue di Devoo: italiano, francese, inglese, arabo (da destra a sinistra), spagnolo. Vale per tutte le app Devoo.
- Prova prima nel ramo `prova`: GitHub apre ogni schermata in ogni lingua e salva le foto nel ramo `foto`. Poi unisci in `main`, che pubblica l'APK.
- Se cambi i livelli (`tool/crea_livelli.dart`), aumenta `levelSet` in `lib/levels.dart`.
- Non cambiare identificativo Android né chiave di firma: gli aggiornamenti smetterebbero di installarsi.
- La home resta fissa, senza scorrimento.
