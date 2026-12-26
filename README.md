# Goccialù

Gioco di travasi colorati in Flutter (Android e iPhone). Funziona senza internet e senza account.

## Provarla con un computer

Serve Flutter 3.29 o più recente (https://docs.flutter.dev/get-started/install).

    bash tool/prepara.sh      # solo la prima volta; su Windows usa Git Bash
    flutter run               # con il telefono collegato
    flutter build apk         # crea l'APK

Per iPhone servono un Mac con Xcode; l'icona da caricare è `tool/icona_1024.png`.

## Installarla e aggiornarla sul telefono

Scarica l'ultima versione: https://github.com/designer1974/goccialu/releases/latest/download/Goccialu.apk

A ogni modifica su `main` GitHub crea e pubblica un APK nuovo. L'app lo trova all'avvio
e propone "Aggiorna ora". Si può anche cercare a mano in Stile, "Cerca aggiornamenti".

La chiave in `.github/test-signing.keystore` è pubblica e va bene solo per questo canale.
Per il Play Store serve una chiave privata, fuori dal repository.

## Dove si trova cosa

| File | Contenuto |
| --- | --- |
| `lib/engine.dart` | Regole, livelli, risolutore, codice amici |
| `lib/game.dart` | Partita: mosse, consigli, contenitore magico |
| `lib/game_screen.dart` | Schermata di gioco e animazioni |
| `lib/vessel.dart` | Disegno dei vasi, pollice in su, simboli |
| `lib/screens.dart` | Home, Livelli, Stile, Progressi, Con amici |
| `lib/store.dart` | Salvataggi, suoni, vibrazione |
| `lib/update.dart` | Aggiornamenti dentro l'app |
| `lib/theme.dart` | Colori e caratteri |

Suoni creati per questo progetto. Caratteri Unbounded e Figtree con licenza OFL (in `assets/fonts`).
