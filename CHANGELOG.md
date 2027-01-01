# Änderungen

## 1.35.1 – 01.01.2027

- `noctra sync`: Eine Datei, die auf dem Mac anders geschrieben ist als auf den anderen Rechnern, zum Beispiel `One` und `one` oder mit anders gespeicherten Umlauten, kommt nach dem Löschen nicht mehr zurück
- `noctra sync`: Ein alter Eintrag in der Liste der gelöschten Dateien löscht keine Datei mehr, die danach umbenannt und neu aufgenommen wurde

## 1.35.0 – 01.01.2027

- `noctra backdrop`: ein bewegter Hintergrund hinter dem Text, in kitty ab 0.49 und in Ghostty: Nordlicht, Sternennebel, Wasser, Schnee und Glut, in den Farben deines Themes und in drei Stärken. Anfangs aus
- In kitty bewegt er sich nur, solange du in dem Fenster arbeitest oder ein Programm dort etwas ausgibt, und steht danach still
- Die README zeigt Noctra in Bewegung

## 1.34.0 – 01.01.2027

- `noctra ai until "just test"` und `/until`: Die KI arbeitet in Runden, bis dein Befehl durchläuft. Noctra startet ihn selbst, höchstens acht Runden, `/undo` nimmt alle zurück
- Nach jeder Aufgabe mit Änderungen steht, welcher Befehl danach erfolgreich lief, oder dass sie ungeprüft sind. Geänderte Tests werden genannt

## 1.33.0 – 01.01.2027

- `noctra workspace restore` bringt nach einem Neustart des Rechners alle Sitzungen, Fenster, Aufteilungen und Ordner von tmux zurück, auch als erster Eintrag in `noctra project`. Gemerkt werden nur Orte und Programmnamen, nie Eingaben oder Ausgaben
- Strg+A, dann `t` öffnet ein schwebendes Terminal, das beim Ausblenden weiterläuft
- `noctra note` und Strg+A, dann `N`: Notizen zu jedem Projekt

## 1.32.0 – 01.01.2027

- `noctra scene`: sechs lebendige Szenen, die auf die Maus reagieren: Koi-Teich, Sternenflug, Lagerfeuer, Feuerwerk, Nordlicht und Code-Regen, in den Farben deines Themes
- `noctra scene saver 10`: Bildschirmschoner nach 10 Minuten ohne Eingabe, anfangs aus. Er sperrt nichts

## 1.31.0 – 01.01.2027

- `noctra speed`: Internet-Test mit Live-Kurven für Download und Upload. Eine Note zeigt, wie viel langsamer Antworten unter Last kommen, und ob es für Videoanrufe oder Spiele reicht
- `noctra speed history` zeigt frühere Ergebnisse, `--json` gibt sie für Skripte aus. Gemessen wird nur, wenn du den Befehl startest

## 1.30.0 – 01.01.2027

- `noctra ssh --tiles web1 web2`: mehrere Server nebeneinander in tmux. In der Auswahl markiert Tab mehrere
- Strg+A, dann `b` tippt in alle Teile eines Fensters zugleich, der Rahmen ist dann rot
- `noctra ssh --run "uptime" web1 web2` führt einen Befehl auf mehreren Servern gleichzeitig aus
- `noctra ssh --look web1` zeigt Last, Speicher, Platte, Sitzungen von tmux und screen und laufende Container eines Servers und öffnet sie

## 1.29.0 – 01.01.2027

- `noctra db` folgt Verweisen: `f` springt von einem Fremdschlüssel zur passenden Zeile und zeigt umgekehrt alle Tabellen, die auf eine Zeile verweisen, samt Anzahl. Esc führt zurück
- `noctra db explain` und die Taste `x` zeigen den Plan einer Abfrage. Die Ansicht hebt Schritte hervor, die alle Zeilen durchgehen
- Strg+R zeigt frühere Fragen in SQL, `*` merkt sich eine dauerhaft. Mit einem Leerzeichen am Anfang wird eine Frage nicht gespeichert, und was Noctra ablehnt, ebenfalls nicht
- `e` speichert die Ansicht als CSV oder JSON, `?` zeigt alle Tasten

## 1.28.0 – 30.12.2026

- `noctra sync` gleicht Gelöschtes ab: Noctra fragt einmal, ob eine hier gelöschte Datei auch auf den anderen Rechnern verschwinden soll, und sichert sie dort vorher. Was dort inzwischen geändert wurde, bleibt. Alle Rechner brauchen dafür diese Version
- `noctra sync` bleibt nicht mehr stehen, wenn ein Link ins Leere zeigt oder eine Datei nicht lesbar ist
- `noctra sync`: Dateinamen mit Umlauten bleiben zwischen Mac und Linux gleich, und eine Datei, in der jetzt ein privater Schlüssel steht, wandert nicht mehr bei jedem Lauf hin und her
- Terminal von macOS: Nach dem Ändern eines eigenen Themes lädt Noctra das Profil auf Wunsch selbst neu

## 1.27.0 – 30.12.2026

- `noctra theme new`: ein Assistent für eigene Themes mit Live-Vorschau. Noctra findet aus Hintergrund und Akzent die übrigen Farben, zeigt den Kontrast jeder Farbe und repariert, was schlecht lesbar ist
- `noctra theme import` liest Themes von kitty, Ghostty und Windows Terminal, `noctra theme check` prüft den Kontrast. Dazu kommen `noctra theme edit` und `noctra theme remove`
- Eigene Themes sind reine Farbdateien, nichts darin wird ausgeführt. `noctra sync` gleicht sie mit ab
- `noctra db`: Im schmalen Fenster lässt die Hilfezeile ganze Einträge weg, statt „q beenden“ abzuschneiden

## 1.26.0 – 30.12.2026

- `noctra db`: Tabellen und Zeilen der Datenbanken eines Projekts ansehen, sortieren, durchsuchen und in SQL befragen, ohne etwas zu ändern
- Findet SQLite-Dateien, `DATABASE_URL` und ähnliche Variablen sowie PostgreSQL, MySQL und MariaDB in Containern. Dort ist kein weiteres Programm nötig
- `noctra db query` und `noctra db show` geben Ergebnisse als Tabelle, JSON oder CSV aus
- `noctra env`: Ein unterbrochenes Löschen oder Ersetzen lässt keine alten Teile im Schlüsselbund zurück, und fehlt die Notiz zu einem Projekt, zeigt der Eintrag selbst, zu welchem Ordner er gehört

## 1.25.0 – 30.12.2026

- `noctra env`: Passwörter und Schlüssel eines Projekts liegen im Schlüsselbund des Systems, `noctra run` und `noctra env run` geben sie dem Programm beim Start mit
- `.env` bleibt gleichberechtigt: Programme lesen die Datei wie bisher, `noctra env file on` lässt sie von Noctra laden, `noctra env import` und `noctra env export` wechseln in beide Richtungen. Noctra warnt, wenn Git die Datei nicht ignoriert
- Der KI-Agent bekommt die Variablen nicht, auch nicht über `noctra run`
- Französisch und Türkisch: die Texte der letzten Versionen siezen jetzt wie der Rest

## 1.24.0 – 30.12.2026

- `noctra ai setup ollama`: der Agent arbeitet mit einem Modell auf dem eigenen Rechner, ohne Schlüssel und ohne Kosten. Angeboten werden nur Modelle, die Werkzeuge benutzen können und wirklich hier laufen. Lange Gespräche werden rechtzeitig zusammengefasst, statt dass das Modell ihren Anfang still vergisst. Auch `noctra commit` und Alt+A arbeiten damit
- Portugiesisch: die Texte der letzten beiden Versionen sind jetzt im gleichen brasilianischen Portugiesisch wie der Rest
- `noctra status`: eine doppelt eingetragene Webseite zählt nur noch einmal

## 1.23.0 – 30.12.2026

- `noctra status`: überwacht Webseiten (Antwort, Tempo, Ende des Zertifikats) und die CI von GitHub-Projekten, auch eine CI, die auf dem eigenen Rechner läuft und GitHub nur das Ergebnis meldet. Störungen zuerst im Dashboard und in tmux, dazu eine Benachrichtigung, wenn etwas ausfällt und wenn es wieder läuft
- Eigene Gadgets: ein beliebiges Programm in `~/.config/noctra/gadgets`, seine Ausgabe wird zur Karte, auf Wunsch mit Farben, Balken und Kurven, auch in tmux und unter der Begrüßung. `noctra gadgets new kaffee` legt eines an, `noctra gadgets test kaffee` zeigt es mit allen Fehlern

## 1.22.0 – 30.12.2026

- Benachrichtigung, wenn ein Befehl länger als 20 Sekunden gedauert hat und sein Fenster nicht im Blick ist, in jedem Terminal, in tmux und über SSH. `noctra notify 60` ändert die Zeit, `noctra notify off` schaltet sie aus. Genannt wird nur das Programm, nie Optionen oder Dateinamen
- `noctra agenda`: Termine aus Kalenderdateien oder der privaten Adresse eines Kalenders, auch Serien, verschobene Termine und die Zeitzonen von Outlook. Im Dashboard, unter der Begrüßung und als Uhrzeit in tmux
- Die Katze bewegt sich natürlich: Sie bremst, bleibt stehen, dreht sich um, setzt und legt sich in Schritten hin und streckt sich nach dem Schlafen. Sie setzt sich dort hin, wo sie gerade ist. Vorher sprang sie dafür immer an dieselbe Stelle links
- Kurze Lastspitzen machen die Katze nicht mehr nervös

## 1.21.0 – 30.12.2026

- `noctra dash` oder Strg+A, dann `i`: Live-Dashboard mit Uhr, Wetter, Prozessor, Arbeitsspeicher, Netzwerk, Grafikkarte, Akku, Speicherplatz, Musik, eigenen Commits, Kalender, fleißigen Programmen, Containern, Weltuhr und GitHub
- Eine Katze wohnt im Dashboard: Sie rennt bei viel Last, tanzt zu Musik, arbeitet im Fokus mit, schläft nachts und freut sich über Commits. `noctra cat` zeigt sie im ganzen Fenster
- Hinter ihr regnet, schneit oder gewittert es wie am gewählten Ort, ohne Ort sieht man die Jahreszeit
- Zwei Darstellungen: `noctra gadgets quality high` mit doppelter Auflösung und mehr Bildern, `eco` sparsam, `auto` passend zu Netzteil, Akku und SSH
- Kleine Werte stehen auch in der Leiste von tmux und unter der Begrüßung im neuen Tab
- `noctra gadgets` schaltet jedes Gadget ein und aus, auch Leiste, Begrüßung oder alles zusammen
- Das Wetter kommt von Open-Meteo.com, erst nach `noctra gadgets city Hamburg`
- `noctra focus 25` misst eine Fokuszeit und meldet sich am Ende, `noctra todo` führt eine kurze Aufgabenliste
- Die englische README ist jetzt die Startseite und so ausführlich wie die deutsche (`README.de.md`)
- Behoben: Öffneten sich mehrere Shells gleichzeitig zum ersten Mal, konnte eine die halb geschriebene Datei der anderen lesen

## 1.20.1 – 30.12.2026

Der erste Test auf einem echten Mac (macOS 27, Apple Silicon):

- Behoben: Die Installation unter macOS endete mit einem Fehler, weil es btop dort nicht als fertiges Programm gibt. Noctra nennt jetzt `brew install btop`
- Behoben: Das Profil für iTerm2 startete die Shell aus dem eigenen Standardprofil, zum Beispiel fish, und dessen Starttext. Jetzt startet es immer Zsh mit der Begrüßung
- Offene Tabs in Ghostty folgen dem Theme bei der nächsten Eingabezeile, außer in tmux oder mit eigenen Farben
- Behoben: `noctra doctor` meldete ohne Terminal einen Fehler beim Start von Zsh, der in keinem Fenster auftritt
- `noctra doctor` erkennt ein altes Profil für iTerm2 und nennt es, wenn tmux eine andere Shell als Zsh startet
- Behoben: Nach der Deinstallation blieb ein leerer Ordner von iTerm2 zurück
- Ohne ripgrep sagt der KI-Agent, wie man es nachinstalliert
- `noctra menu` öffnet das Menü, und `--help` erklärt jeden Befehl

## 1.20.0 – 30.12.2026

- Neue Sprachen: Italienisch, Portugiesisch und Türkisch, für Oberfläche, Handbuch und Anleitung
- Behoben: Mit türkischen Systemeinstellungen fand `noctra run` Aufgaben wie `build` nicht, und in der Anleitung fehlten Themen
- Behoben: Mit türkischen Systemeinstellungen erkannte `noctra sync` Namen wie `ID_RSA` nicht als privaten Schlüssel

## 1.19.0 – 30.12.2026

- `noctra theme auto`: hell und dunkel mit dem System, mit je einem Theme deiner Wahl
- Neue Themes `contrast-dark` und `contrast-light` mit hohem Kontrast (WCAG AAA). Mit `auto` kommen sie von selbst, wenn das System mehr Kontrast wünscht
- Offene Shells übernehmen ein neues Theme bei der nächsten Eingabezeile, ohne Neustart

## 1.18.0 – 30.12.2026

- `noctra sync`: dieselben Einstellungen auf allen Rechnern, auf dem eigenen Rechner mit age verschlüsselt, über ein eigenes Git-Repository
- Eigene Dateien und Ordner lassen sich aufnehmen, typische Dateien mit privaten Schlüsseln und Passwörtern bleiben draußen
- Haben zwei Rechner dasselbe geändert, fragt Noctra. Überschriebenes liegt in den Sicherungen

## 1.17.0 – 30.12.2026

- `noctra ssh`: auf jedem Server Prompt, Farben, Kürzel und tmux von Noctra. Dort wird nichts installiert und keine deiner Dateien geändert
- `noctra container`: dasselbe für laufende Container von Podman und Docker
- Dev-Container: Noctra lässt sich in VS Code als Dotfiles eintragen
- Terminals wie kitty funktionieren damit auch auf Servern, die sie nicht kennen

## 1.16.0 – 30.12.2026

- Neovim: einzelne Tests ausführen (Leertaste, `t`), mit ✓ und ✗ neben dem Test und der Meldung in der Zeile
- Neovim: Fehlersuche mit Haltepunkten (F5, F9, F10, F11), auch für einzelne Tests
- Für JavaScript, TypeScript, Python, Go und Rust. Tests und Fehlersuche laufen nur in vertrauten Projekten
- Behoben: Der Sprachserver für Rust startete in Cargo-Projekten nicht

## 1.15.0 – 30.12.2026

- Neu mit Theme, Schrift und Begrüßung: Foot, Konsole, Tilix, Terminator, Xfce Terminal und COSMIC Terminal
- `noctra doctor` erkennt diese Terminals, `noctra doctor --fix` stellt sie auf Noctra um
- Die Deinstallation stellt die früheren Einstellungen dieser Terminals wieder her

## 1.14.4 – 30.12.2026

- Die Begrüßung steht auch neben der KI-Seitenleiste und bleibt beim Öffnen und Schließen stehen
- In schmalen Fenstern bricht die Zeile mit den Kürzeln nicht mehr um

## 1.14.3 – 30.12.2026

- Neben der KI-Seitenleiste, in neuen tmux-Fenstern und mit `noctra project` startet Zsh, auch wenn der Desktop bis zur nächsten Anmeldung noch bash als Shell nennt. Ein schon laufender tmux-Server behält bash, bis er beendet ist

## 1.14.2 – 30.12.2026

- Die Tests des Projekts löschten auf dem Rechner, auf dem sie liefen, den gespeicherten Claude-Schlüssel. Sie erreichen den Schlüsselbund jetzt nicht mehr. Betroffen war nur, wer die Tests selbst ausgeführt hat

## 1.14.1 – 30.12.2026

- Alt+I und Strg+Umschalt+I öffnen die KI-Seitenleiste jetzt auch außerhalb von tmux, vorher schloss sie sich sofort
- `noctra doctor` erkennt, wenn GNOME Terminal oder Ptyxis vor der Installation der Schrift gestartet wurde und deshalb falsche Symbole zeigen kann
- Alacritty: Eine eigene Konfiguration mit dem Abschnitt `general` wird jetzt immer erkannt, in seltenen Fällen wurde sie übersehen

## 1.14.0 – 30.12.2026

- Installation: fragt bei GNOME Terminal, Ptyxis, iTerm2 und dem Terminal von macOS, ob Noctra mit passender Schrift der Standard werden soll
- Animation in jedem Terminal: Beim Öffnen läuft ein Licht über das Logo, ohne die Eingabe aufzuhalten
- KI-Seitenleiste in jedem Terminal mit Alt+I, auch ohne tmux. Ptyxis und GNOME Terminal können Strg+Umschalt+I nicht weitergeben
- `noctra doctor` erkennt, wenn das Terminal noch ein anderes Profil oder eine Schrift ohne Symbole nutzt
- `noctra doctor --fix` behebt gefundene Fehler. Ohne `--fix` fragt es am Ende nach
- Die Deinstallation stellt auch den vorherigen Standard und die Schrift wieder her

## 1.13.0 – 30.12.2026

- `noctra run`, kurz `nr`: startet, testet und baut jedes Projekt mit denselben Befehlen und erkennt Sprache, Framework und Paketmanager
- `noctra new`: neues Projekt aus über 20 Vorlagen, wo es sie gibt den offiziellen, mit Git und fester Version der Sprache
- Neue Installation: Meldet die Shell keine Sprache, gilt die von macOS oder Windows
- Die Umgebung `python` enthält jetzt uv

## 1.12.0 – 29.12.2026

- Neue Sprachen mit `noctra stack`: PHP mit Composer, Ruby, .NET, Kotlin, Swift, Zig, Deno, C und C++, dazu OpenTofu und Helm
- Neovim erkennt Vue, Nuxt, Svelte, Astro, Angular, Tailwind CSS, Prisma, GraphQL und Biome am Projekt und holt ihren Sprachserver
- Neovim: Sprachserver für Docker, Docker Compose und Ruff, Syntaxfarben passend zu deinen Sprachen
- Neovim formatiert mit dem Prettier des Projekts, sonst mit Biome, Ruff oder dem Sprachserver
- Die Nutzungsstatistik von .NET ist ausgeschaltet
- Sicherheit: Ein fremdes Projekt konnte beim Öffnen in Neovim eigene Programme aus `node_modules` starten, auch ohne dein Vertrauen. Behoben, bitte aktualisieren
- Sicherheit: Vertrauen gilt nur noch für den bestätigten Ordner und nicht mehr für einen darüber
- Neovim fragt je Projekt nur noch einmal nach dem Vertrauen

## 1.11.0 – 29.12.2026

- GNOME Terminal und Ptyxis, das Terminal von Fedora: eigenes Profil **Noctra**, das jedem Theme-Wechsel sofort folgt
- Terminal von macOS: für jedes Theme ein Profil zum Laden. Auf einem Mac noch nicht geprüft
- Animationen: `noctra motion off` und `on` für Cursor-Spur, Neovim, Menü und KI. Ohne eigene Wahl gilt die Einstellung des Systems
- Menü: Ein Licht läuft beim Öffnen über das Logo, und es wird in schmalen Fenstern nicht mehr abgeschnitten

## 1.10.1 – 29.12.2026

- Handbuch auf Deutsch, Englisch, Französisch und Spanisch, neu mit Befehlsübersicht und allen Tasten
- README auf dem Stand von heute, neue Bilder von Menü, Agent und Seitenleiste
- Tests prüfen, dass alle Sprachen gleich aufgebaut sind und kein Befehl fehlt

## 1.10.0 – 29.12.2026

- Windows Terminal mit WSL 2: Profil, Farben und Schrift werden aus WSL eingerichtet, `install.ps1` startet alles von Windows aus
- WSL: Neovim kopiert in die Zwischenablage von Windows, Windows verschlüsselt die API-Schlüssel der KI
- Auf echtem Windows noch nicht geprüft. Der Auto-Modus der KI fragt in WSL deshalb weiter vor jedem Befehl
- Neovim 0.13: kein Hinweis auf eine veraltete Funktion mehr beim Kopieren

## 1.9.0 – 29.12.2026

- KI: Jedes Gespräch wird einzeln gespeichert, ein neues überschreibt das alte nicht mehr
- KI: `/sessions` zeigt alle Gespräche, `/resume 2`, `/rename 2 Name` und `/delete 2` öffnen, benennen um und löschen

## 1.8.0 – 29.12.2026

- Anleitung mit Beispielen im Menü, auch mit `noctra guide` und `noctra help ai`
- Neovim: Terminal mit Strg+\, Suche in allen Tasten, Zeilen auskommentieren, Puffer schließen
- Neovim: eigene Einstellungen in `~/.config/noctra/nvim.lua`, auf Wunsch Formatieren beim Speichern

## 1.7.0 – 29.12.2026

- iTerm2, Ghostty, WezTerm und Alacritty bekommen Theme, Schrift und die Taste für die KI-Seitenleiste
- `noctra doctor` erkennt das Terminal und prüft, ob es das Theme nutzt

## 1.6.0 – 29.12.2026

- KI-Seitenleiste: Strg+Umschalt+I öffnet und schließt sie, der Agent arbeitet im Hintergrund weiter
- Gedächtnis: Der Agent merkt sich nach deiner Zustimmung Vorlieben und Entscheidungen, je Projekt oder für alle
- `/compact` fasst lange Gespräche zusammen, bei Bedarf auch automatisch; `/resume` setzt das letzte Gespräch fort
- Auto-Modus mit `/auto`: Änderungen ohne Rückfrage, Befehle in einer Sandbox, `/undo` nimmt Änderungen zurück
- Sicherheit: Neovim fragt, bevor Sprachserver Code aus einem Projekt ausführen können

## 1.5.0 – 29.12.2026

- Der KI-Agent zeigt Antworten, während sie entstehen

## 1.4.0 – 29.12.2026

- Neovim-Startbildschirm mit Farbverlauf und direkten Aktionen
- `noctra doctor` ist kompakt, Fehlendes steht einzeln mit Lösung darunter
- Theme-Auswahl zeigt die Farben jedes Themes

## 1.3.0 – 29.12.2026

- Tab vervollständigt `noctra` mit allen Befehlen, Themes, Sprachen, Stacks und Sicherungen
- Sicherheit: Die Vorschau eines fremden Repositorys kann keine Programme mehr daraus starten
- KI-Agent: umbrochene Zeilen und unsichtbare Zeichen sind in Änderungen klar erkennbar
- Projektauswahl: zuletzt benutzte zuerst, mit Branch und Markierung für laufende Sitzungen

## 1.2.0 – 29.12.2026

- KI-Agent: Änderungen mit Zeilennummern und farbigem Hintergrund, neuer Kopf, Dauer je Antwort
- Markdown im KI-Agenten, in `md` und in `gh` nutzt die Farben des Themes

## 1.1.0 – 29.12.2026

- Lazygit, btop und yazi folgen dem gewählten Theme
- Neue Themes Aurora und Velvet
- Neovim wechselt das Theme, während es geöffnet ist
- `noctra doctor` prüft Git-Name und E-Mail
- Tastenübersicht in zwei Spalten
- Handbuch

## 1.0.0 – 29.12.2026

- Erste Version: Installer, vier Sprachen, Themes, Zsh, kitty, tmux, Neovim, KI-Agent
