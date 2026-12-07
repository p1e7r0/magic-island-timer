<p align="center">
  <img src="docs/icon.png" width="128" alt="Icona di Magic Island">
</p>

<h1 align="center">Magic Island</h1>

<p align="center">
  Un timer che vive attorno al notch del Mac, nello stile della Dynamic Island di iOS.<br>
  Nero e arancione, niente icona nel Dock né nella barra dei menu.
</p>

<p align="center">
  <a href="README.md">English</a> · <strong>Italiano</strong>
</p>

<p align="center">
  <img src="docs/island-compact.png" width="640" alt="Un timer attivo accanto al notch">
</p>

## Cosa fa

- **Nessun timer**: l'isola è invisibile. Porta il puntatore sul notch e compaiono i preferiti.
- **Timer attivo**: icona del timer a sinistra del notch e conto alla rovescia arancione a destra.
- **Clic sull'isola**: si espande con pausa e annulla.
- **Timer custom**: scegli una durata qualsiasi con − e + (o scorrendo) e avviala.
- **Tempo scaduto**: l'isola si apre, pulsa e suona finché non la clicchi.

| Preferiti | Timer custom |
| --- | --- |
| <img src="docs/island-favorites.png" width="400" alt="I preferiti sotto il notch"> | <img src="docs/island-custom.png" width="400" alt="Editor del timer custom"> |

| Timer espanso | Impostazioni |
| --- | --- |
| <img src="docs/island-expanded.png" width="400" alt="Timer espanso con pausa e annulla"> | <img src="docs/settings.png" width="260" alt="Finestra impostazioni con preferiti e scorciatoie"> |

Le immagini qui sopra sono generate dalle viste dell'app (in inglese: l'app segue la lingua di sistema).

## Requisiti

- macOS 14 o successivo
- Xcode 16 o successivo (toolchain Swift 6) per compilare

## Installazione

Clona questo repository, poi dalla sua cartella:

```bash
bin/install.sh
```

Lo script compila l'app, la copia in `~/Applications/MagicIsland.app`, collega il comando `island` in `~/.local/bin` e avvia l'isola. Controlla che `~/.local/bin` sia nel tuo `PATH`.

### Avvio al login

```bash
bin/login-item.sh on
```

Aggiunge un launch agent che apre l'isola a ogni login. Si toglie con `bin/login-item.sh off`.

## Comandi

Il modo più veloce per avviare un timer è il comando `island` senza argomenti: fa ripartire l'ultimo timer.

```
island                  avvia l'ultimo timer
island 25               25 minuti (anche 90s, 1h30m, 2:30)
island 10 pasta         timer con un nome
island focus            avvia un preferito per nome (basta l'inizio: island f)
island pause            pausa / riprendi
island stop             ferma il timer
island status           tempo rimanente
island list             elenco dei preferiti
island save tè 3m       salva un preferito
island rm tè            elimina un preferito
island settings         apre le impostazioni
island quit             chiude l'isola
```

I comandi che avviano un timer aprono l'isola da soli quando non è in esecuzione.

## Scorciatoie da tastiera

| Tasti | Azione |
| --- | --- |
| ⌃⌥⌘T | avvia l'ultimo timer |
| ⌃⌥⌘1 … ⌃⌥⌘9 | avvia il preferito in quella posizione |
| ⌃⌥⌘P | pausa / riprendi |
| ⌃⌥⌘X | ferma il timer |
| ⌃⌥⌘, | apre le impostazioni |

Le scorciatoie funzionano mentre l'isola è in esecuzione. Lo stesso elenco è visibile nelle impostazioni.

## Preferiti

Apri le impostazioni dall'ingranaggio nell'isola, con `island settings` o con ⌃⌥⌘, per aggiungere, rinominare, riordinare (trascinando) ed eliminare i preferiti. Le durate accettano `25m`, `90s`, `1h30m` o `2:30`.

Preferiti, ultimo timer e timer attivo sono salvati in `~/Library/Application Support/MagicIsland/store.json`.

## Da sapere

- L'app segue la lingua di sistema: italiano se è la prima, inglese altrimenti.
- Su un Mac senza notch l'isola scende dal centro in alto dello schermo. Questa modalità non è ancora stata provata su hardware reale.
- Magic Island è un progetto indipendente, non affiliato ad Apple.

## Disinstallazione

```bash
bin/login-item.sh off
```

```bash
island quit
```

```bash
rm -rf ~/Applications/MagicIsland.app ~/.local/bin/island ~/Library/Application\ Support/MagicIsland
```

## Sviluppo

```bash
swift test
```

- `Sources/IslandCore`: durate, preferiti, timer, comandi e salvataggio.
- `Sources/MagicIsland`: l'app (pannello sopra il notch, viste SwiftUI, impostazioni, scorciatoie).
- `Sources/IslandCommandLine`: il comando `island`.
- `bin/make-icon.swift`: ridisegna l'icona dell'app (`swift bin/make-icon.swift`).

## Licenza

Rilasciato con [licenza MIT](LICENSE).
