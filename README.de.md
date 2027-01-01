# Noctra

Das Terminal für alle, die bauen: Zsh, kitty, tmux, Neovim, ein KI-Agent und über 30 Entwicklerwerkzeuge in einem Guss.
Nutzt du lieber GNOME Terminal, Ptyxis, iTerm2, das Terminal von macOS, Ghostty, WezTerm, Alacritty, Foot, Konsole, Tilix, Terminator, Xfce Terminal, COSMIC Terminal oder Windows Terminal, bekommen sie dasselbe Theme.
Ein Skript richtet alles ein. [English version](README.md)

![Szenen, Dashboard, Datenbank und Themes in 40 Sekunden](docs/images/demo.gif)

## Installation

```sh
git clone https://github.com/alfavers/noctra.git && cd noctra && ./install.sh
```

Danach kitty öffnen. Voraussetzung ist Linux oder macOS mit `git` und `curl`. Unter Windows läuft Noctra in WSL 2, die Schritte
stehen im [Handbuch](docs/manual.de.md#windows-terminal-mit-wsl-2). Auf echtem Windows ist es noch nicht erprobt.
Alle Werkzeuge landen in deinem Home-Verzeichnis. Root wird nur für fehlende Systempakete und die Login-Shell gebraucht, und der Befehl wird vorher angezeigt.

| Option | Wirkung |
|---|---|
| `--yes` | alle Fragen mit Ja beantworten |
| `--lang de\|en\|es\|fr\|it\|pt\|tr` | Sprache |
| `--theme night\|aurora\|velvet\|ember\|dawn\|contrast-dark\|contrast-light` | Theme |
| `--stacks node,python,go` | Programmiersprachen: `node`, `python`, `go`, `rust`, `java`, `flutter`, `cloud` |
| `--name Hadi` | Name in der Begrüßung |
| `--no-desktop` | ohne kitty und Schrift, etwa für Server |
| `--config-only` | nur die Konfiguration, ohne Downloads |

## Bedienung

![Menü](docs/images/menu.png)

`noctra` öffnet das Menü. Alles geht auch direkt:

| Befehl | Zweck |
|---|---|
| `noctra ai` | KI-Agent im aktuellen Projekt |
| `noctra project` oder `p` | Projekt wählen, tmux mit Editor, Shell und Lazygit öffnen |
| `noctra run test` oder `nr test` | Projekt starten, testen oder bauen, egal in welcher Sprache |
| `noctra env set NAME` | Geheimnisse eines Projekts im Schlüsselbund, `noctra run` gibt sie mit. `.env`-Dateien gehen weiterhin, `noctra env import` übernimmt sie |
| `noctra db` | Datenbanken des Projekts ansehen und Verweisen zwischen Tabellen folgen, nur lesend: SQLite, PostgreSQL, MySQL und MariaDB, auch in Containern |
| `noctra new next shop` | neues Projekt aus einer von über 20 Vorlagen |
| `noctra workspace` | bringt Sitzungen, Fenster und Ordner von tmux nach einem Neustart zurück |
| `noctra note` | Notizen zu jedem Projekt, in tmux mit Strg+A, dann `N` |
| `noctra float` | schwebendes Terminal, das bleibt, in tmux mit Strg+A, dann `t` |
| `noctra scene` | lebendige Szenen, die auf die Maus reagieren: Koi-Teich, Sternenflug, Lagerfeuer, Feuerwerk, Nordlicht, Code-Regen; auch als Bildschirmschoner |
| `noctra backdrop` | bewegter Hintergrund hinter dem Text, in kitty und Ghostty: Nordlicht, Sternennebel, Wasser, Schnee, Glut |
| `noctra speed` | Internet-Test mit Live-Kurven, Note für Antworten unter Last und Verlauf |
| `noctra ssh web1` | auf einen Server, mit Prompt, Farben und Kürzeln; `--tiles` öffnet mehrere nebeneinander, `--run` schickt einen Befehl an alle, `--look` zeigt, was dort läuft |
| `noctra container` | dasselbe für laufende Container |
| `noctra sync` | Einstellungen und Dateien verschlüsselt mit anderen Rechnern abgleichen, auch Gelöschtes |
| `noctra guide` | Anleitung mit Beispielen |
| `noctra theme` | Theme mit Live-Vorschau wechseln, `noctra theme auto`: hell und dunkel mit dem System |
| `noctra theme new` | eigenes Theme gestalten, Noctra prüft den Kontrast |
| `noctra motion off` | Animationen abschalten |
| `noctra dash` | Live-Dashboard mit Wetter, Rechner, Aufgaben und Katze, `noctra cat`: nur die Katze |
| `noctra gadgets` | jedes Gadget ein- oder ausschalten, `noctra gadgets city Hamburg`: Ort für das Wetter, `noctra gadgets quality high` oder `eco`: fein oder sparsam |
| `noctra focus 25` | Fokus-Timer |
| `noctra todo Text` | Aufgabe notieren |
| `noctra agenda` | deine Termine, `noctra agenda add`: Kalenderdatei oder private Adresse eines Kalenders |
| `noctra status add example.com` | überwacht deine Webseiten, `noctra status add besitzer/projekt`: die CI eines GitHub-Projekts |
| `noctra gadgets new kaffee` | ein eigenes Gadget: ein beliebiges Programm, seine Ausgabe wird zur Karte |
| `noctra notify 30` | Benachrichtigung, wenn ein Befehl länger als 30 Sekunden gedauert hat und du woanders bist, `off` schaltet sie aus |
| `noctra lang` | Sprache wechseln |
| `noctra stack rust` | Programmiersprache hinzufügen |
| `noctra commit` | Commit-Nachricht vorschlagen lassen |
| `noctra keys` | Tastenkürzel |
| `noctra doctor --fix` | Installation prüfen und Fehler beheben |
| `noctra bench` | Startzeit messen |
| `noctra install` | Einrichtung ergänzen oder reparieren |
| `noctra update` | aktualisieren |
| `noctra restore` | Sicherungen auflisten und zurückspielen |
| `noctra uninstall` | aus deiner Konfiguration entfernen |

![Bewegte Hintergründe](docs/images/backdrop.png)

`noctra backdrop`: Nordlicht, Sternennebel, Wasser und Glut hinter dem Text, in kitty und Ghostty

Ausführlich steht alles im Handbuch: [Deutsch](docs/manual.de.md) · [English](docs/manual.en.md) · [Français](docs/manual.fr.md) · [Español](docs/manual.es.md) · [Italiano](docs/manual.it.md) · [Português](docs/manual.pt.md) · [Türkçe](docs/manual.tr.md)

![Editor, Diff, Lazygit und Dateimanager in einem Theme](docs/images/tools.png)

![Night, Aurora, Velvet und Dawn](docs/images/themes.png)

![Der Assistent für ein eigenes Theme mit Vorschau und Kontrast](docs/images/theme-new.png)

`noctra theme new` gestaltet dein eigenes Theme: Du wählst Hintergrund und Akzent, Noctra findet die übrigen Farben und prüft, dass alles lesbar bleibt. `noctra theme import` liest Themes von kitty, Ghostty und Windows Terminal.

## Gadgets

![Dashboard mit Katze, Wetter und Rechner](docs/images/dash.png)

Uhr, Wetter, Prozessor, Arbeitsspeicher, Netzwerk, Akku, Fokus-Timer, Aufgaben, Termine, Musik, eigene Commits, Kalender und mehr. Kleine
Werte stehen auch in tmux und unter der Begrüßung. Die Katze merkt, was los ist, und hinter ihr regnet oder schneit es wie bei dir.
Alles lässt sich einzeln ausschalten, und du wählst zwischen feiner und sparsamer Darstellung. Das Wetter kommt von Open-Meteo.com, erst nachdem du einen Ort genannt hast.

## KI-Agent

`noctra ai setup` wählt Anbieter und Modell: **Claude**, **OpenAI**, **Mistral**, deine vorhandene Anmeldung bei
**Claude Code** oder mit **Ollama** ein Modell auf deinem eigenen Rechner, ohne Schlüssel und ohne Kosten. API-Schlüssel liegen im Schlüsselbund des Systems oder in `ANTHROPIC_API_KEY`, `OPENAI_API_KEY`
und `MISTRAL_API_KEY`, nie im Klartext in einer Datei von Noctra. In WSL verschlüsselt sie Windows.

![KI-Seitenleiste neben dem Editor](docs/images/side.png)

![Agent](docs/images/agent.png)

- Strg+Umschalt+I oder Alt+I öffnet ihn als Seitenleiste. Er arbeitet weiter, wenn sie zu ist.
- Er hat ein Gedächtnis und fasst lange Gespräche zusammen.
- Jedes Gespräch bleibt gespeichert. `/sessions` zeigt alle zum Öffnen, Umbenennen und Löschen.
- `noctra ai until "just test"` arbeitet in Runden, bis der Befehl wirklich durchläuft. Noctra startet ihn selbst, und ungeprüfte Änderungen sind gekennzeichnet.
- Im Auto-Modus (`/auto`) arbeitet er selbstständig. Seine Befehle laufen dann in einer Sandbox ohne Netz (nur Linux).
- Der Agent liest nur im Projektordner. Dateien wie `.env` und private Schlüssel sind gesperrt.
- Jede Änderung siehst du als Diff, jeden Befehl im Klartext. Beides braucht deine Zustimmung, außer im Auto-Modus.
- Ein bestätigter Befehl läuft mit deinen Rechten und ist nicht auf den Projektordner beschränkt.
- Gelesene Inhalte gehen an den gewählten Anbieter. Dort gelten dessen Bedingungen und Preise.
- **Alt+A** macht aus Text in der Eingabezeile einen Befehl, ohne ihn auszuführen.

## Eigene Anpassungen

Noctra schreibt nur einen markierten Block an den Anfang deiner Dateien. Alles darunter gehört dir und hat Vorrang.
Eigene Zsh-Einstellungen gehören nach `~/.config/noctra/local.zsh`. Hast du ein eigenes `~/.config/nvim`, bleibt es aktiv.

## Entwicklung

`just check` führt alle Prüfungen aus. `./install.sh --dev` benutzt den Checkout direkt.
Eine neue Sprache ist eine Datei in `locales/`, ein neues Theme eine Datei in `themes/`; die Tests prüfen beides.

Dokumente: [Handbuch](docs/manual.de.md) · [Änderungen](CHANGELOG.md)

## Lizenz

Copyright 2026 Hadi Mortazavi. Es gilt die [PolyForm Internal Use License 1.0.0](LICENSE.md): Du darfst Noctra benutzen und für
dich oder deine Firma anpassen, aber nicht weitergeben, auch nicht verändert. Zusätzlich ist die private Nutzung zu denselben
Bedingungen erlaubt. Der Quelltext ist einsehbar, Noctra ist aber keine Open-Source-Software.
