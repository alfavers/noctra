# Handbuch – Noctra

Deutsch · [English](manual.en.md) · [Français](manual.fr.md) · [Español](manual.es.md) · [Italiano](manual.it.md) · [Português](manual.pt.md) · [Türkçe](manual.tr.md)

## Der erste Tag

1. kitty öffnen. Die Begrüßung zeigt die wichtigsten Kürzel.
2. `noctra` eingeben und das Menü ansehen. Dort steht auch eine kurze **Anleitung**.
3. `p` eingeben und ein Projekt wählen. Zuletzt benutzte stehen oben, ● heißt: läuft bereits. Es öffnet sich tmux mit den Fenstern *code*, *shell* und *git*.
4. Mit **Strg+A**, dann **d** das Projekt verlassen. Alles läuft weiter, `p` bringt dich zurück.

## Shell

| Eingabe | Wirkung |
|---|---|
| Tab | Vervollständigung mit Suche und Vorschau |
| → | grauen Vorschlag übernehmen |
| ↑ | letzter Befehl, der so beginnt wie das Getippte |
| Strg+R | gesamten Verlauf durchsuchen |
| Strg+T / Alt+C | Datei einfügen / in Ordner wechseln |
| Strg+X, Strg+E | Befehl im Editor bearbeiten |
| Alt+A | Beschreibung in einen Befehl umwandeln (KI) |
| `z name` | zu einem häufig besuchten Ordner springen |
| `y` | Dateimanager; die Shell folgt beim Beenden |
| `ll`, `la`, `lt` | Liste, mit versteckten Dateien, als Baum |
| `b datei` / `md datei` | Datei farbig / Markdown gesetzt anzeigen |
| `v datei` / `btop` | Editor / Systemmonitor |
| `mkcd ordner` / `..` / `...` | Ordner anlegen und betreten / eine Ebene hoch / zwei |

Git-Kürzel: `g` Git, `gs` Status, `ga` Vormerken, `gd` Diff, `gds` vorgemerkter Diff, `gc` Commit, `gcm` Commit mit KI-Vorschlag,
`gl` Verlauf, `gp` Push, `gpl` Pull, `gsw` Branch wechseln, `lg` Lazygit. `git dft` zeigt einen Diff nach Syntax.

`noctra` und Tab zeigt alle Befehle. Tab ergänzt auch Themes, Sprachen, Stacks und Sicherungen.

## kitty

| Tasten | Wirkung |
|---|---|
| Strg+Umschalt+T | neuer Tab im selben Ordner |
| Strg+Umschalt+Enter | Fenster teilen |
| Strg+Umschalt+Minus / Strg+Umschalt+\ | untereinander / nebeneinander teilen |
| Strg+Umschalt+I oder Alt+I | KI-Seitenleiste auf und zu |
| Alt+Pfeiltasten | Fenster wechseln |
| Strg+Umschalt+Z | Fenster groß und zurück |
| Strg+Plus / Strg+Minus | Schriftgröße, Strg+0 setzt zurück |

## tmux

Jedes Kürzel beginnt mit **Strg+A**.

| Danach | Wirkung |
|---|---|
| `c` / `1`–`9` | neues Fenster / Fenster wählen |
| <code>&#124;</code> / `-` | nebeneinander / untereinander teilen |
| `h` `j` `k` `l` | Bereich wechseln, groß geschrieben: Größe ändern |
| `p` / `g` | Projekt / Lazygit als Overlay |
| `t` | schwebendes Terminal auf und zu, es bleibt erhalten (`noctra float`) |
| `N` | Notizen zum Projekt |
| `b` | in alle Bereiche zugleich tippen |
| `a` | KI-Seitenleiste auf und zu |
| `i` | Dashboard mit Katze und Wetter |
| `[`, dann `v` und `y` | blättern, markieren, kopieren |
| `r` | Konfiguration neu laden |

## Arbeitsbereiche, schwebendes Terminal und Notizen

**Nach einem Neustart des Rechners** ist tmux leer. Noctra merkt sich jede Minute, wo du warst:

- **Wiederherstellen:** `noctra project` bietet es in der ersten halben Stunde als ersten Eintrag an. Jederzeit geht `noctra workspace restore`, `noctra workspace` zeigt die letzten Stände und `noctra workspace restore 2` nimmt einen älteren.
- **Was zurückkommt:** Sitzungen, Fenster, Aufteilung und Ordner. Neovim, Vim, Helix, Lazygit, Lazydocker, Yazi, btop, htop und k9s starten wieder, alles andere bekommt eine Shell.
- **Was nicht gespeichert wird:** Eingaben, Ausgaben und die Argumente von Programmen. Die Dateien liegen nur auf diesem Rechner.
- **Abschalten:** `noctra workspace off`, Gemerktes löscht `noctra workspace forget`.

**Schwebendes Terminal:** Strg+A, dann `t` öffnet es über deinem Fenster, dieselben Tasten blenden es aus. Was darin läuft, läuft weiter. Jede Sitzung hat ihr eigenes. `exit` beendet es.

**Notizen:** Strg+A, dann `N` öffnet die Notizen zum Projekt in deinem Editor. `noctra note Zertifikat erneuern` hängt eine Zeile an, `noctra note show` zeigt alles. Außerhalb von Projekten gibt es eine gemeinsame Datei. Sie liegen in `~/.local/share/noctra/notes`, nicht im Repository.

## Neovim

Die Leertaste öffnet nach kurzer Zeit eine Übersicht aller Befehle.

| Tasten | Wirkung |
|---|---|
| Leertaste, Leertaste | Datei suchen |
| Leertaste, `f` `g` | Text im Projekt suchen |
| Leertaste, `f` `b` / `f` `r` | offene / zuletzt benutzte Dateien |
| Leertaste, `f` `s` / `f` `d` | Symbole der Datei / Fehler und Warnungen |
| Leertaste, `e` | Dateibaum |
| `gd` / `K` | zur Definition / Dokumentation |
| Leertaste, `c` `a` / `c` `r` / `c` `f` | Aktion / Umbenennen / Formatieren |
| Leertaste, `c` `d` / `g` `l` | Meldung an dieser Stelle / Commits |
| Leertaste, `g` `g` / `g` `d` / `g` `h` | Lazygit / Änderungen einblenden / Verlauf der Stelle |
| Leertaste, `t` `t` / `t` `f` / `t` `a` | Test an dieser Stelle / alle der Datei / alle des Projekts |
| Leertaste, `t` `l` / `t` `o` / `t` `s` | letzten Test wiederholen / Ausgabe / Übersicht |
| F9 oder Leertaste, `d` `b` | Haltepunkt setzen und entfernen, mit Bedingung `d` `B` |
| F5 oder Leertaste, `d` `c` | Programm mit Fehlersuche starten, danach weiterlaufen |
| Leertaste, `t` `d` | Test an dieser Stelle mit Fehlersuche starten |
| Leertaste, `d` `n` / `d` `i` / `d` `o` | nächste Zeile / in die Funktion / aus ihr heraus |
| Leertaste, `d` `v` / `d` `u` / `d` `x` | Wert unter dem Cursor / Ansicht auf und zu / beenden |
| Leertaste, `/` / `x` / `?` | Zeile auskommentieren / Puffer schließen / alle Tasten durchsuchen |
| Leertaste, `w` / `q` | speichern / schließen |
| Strg+H / J / K / L | Fenster wechseln |
| Strg+\ | Terminal auf und zu; darin zweimal Esc zum Blättern und Kopieren |

Eigene Einstellungen gehören nach `~/.config/noctra/nvim.lua`, zum Beispiel `vim.g.format_on_save = true`.

Sprachserver installieren sich beim ersten Start im Hintergrund. `:Mason` zeigt den Stand.
Server für TypeScript, Python, Rust, Go, Java und Dart können Code aus dem Projekt ausführen. Deshalb fragt der Editor beim ersten
Öffnen, ob du dem Projekt vertraust. `:NoctraTrust` ändert die Antwort auf ja, `:NoctraTrust!` auf nein.

### Tests und Fehlersuche

Das geht für JavaScript und TypeScript (Vitest, Jest), Python (pytest, unittest), Go und Rust. ✓ und ✗ stehen neben dem Test, die Meldung in der Zeile
mit dem Fehler. Beim Anhalten zeigt die Ansicht Variablen, Aufrufe, Haltepunkte und die Ausgabe. Das Programm zur Fehlersuche lädt Noctra beim ersten Mal
herunter. Tests und Programme laufen nur in Projekten, denen du vertraust.
F10 und F11 gehen auch: nächste Zeile und in die Funktion. In GNOME Terminal und Ptyxis schaltet F11 stattdessen das Vollbild um.

## Befehle

| Befehl | Zweck |
|---|---|
| `noctra` | Menü öffnen |
| `noctra help` / `noctra help Thema` | alle Befehle zeigen / Anleitung zu einem Thema, zum Beispiel `ai` oder `git` |
| `noctra guide` | Anleitung mit Themenauswahl |
| `noctra project`, `p` | Projekt wählen und in tmux öffnen |
| `noctra workspace` / `noctra workspace restore` | gemerkte Arbeitsbereiche zeigen / wiederherstellen |
| `noctra note` / `noctra note …` | Notizen zum Projekt öffnen / eine Zeile anhängen |
| `noctra run`, `nr` | Aufgaben des Projekts zeigen und ausführen: `nr test`, `nr build`, `nr start` |
| `noctra env` / `noctra env set NAME` | Variablen des Projekts / ein Geheimnis in den Schlüsselbund legen |
| `noctra db` / `noctra db query SQL` | Datenbanken des Projekts ansehen / in SQL fragen |
| `noctra new` / `noctra new next shop` | neues Projekt aus einer Vorlage |
| `noctra ssh` / `noctra ssh web1` | Server wählen / mit Noctra verbinden |
| `noctra ssh --tiles web1 web2` / `--run "uptime" web1 web2` / `--look web1` | mehrere Server nebeneinander / ein Befehl für alle / zeigen, was dort läuft |
| `noctra speed` | Geschwindigkeit des Internets messen |
| `noctra scene` / `noctra scene saver 10` | lebendige Szenen, auch als Bildschirmschoner |
| `noctra backdrop` / `noctra backdrop off` | bewegter Hintergrund hinter dem Text |
| `noctra container` | laufenden Container wählen und mit Noctra betreten |
| `noctra sync` / `noctra sync add .gitconfig` | Einstellungen mit anderen Rechnern abgleichen / weitere Datei aufnehmen |
| `noctra ai`, `ai` | KI-Agent, siehe unten |
| `noctra ai until "just test"` | die KI arbeitet, bis der Befehl durchläuft |
| `noctra commit`, `gcm` | Commit-Nachricht für vorgemerkte Änderungen vorschlagen lassen |
| `noctra theme` | Theme mit Live-Vorschau wechseln, oder direkt: `noctra theme dawn` |
| `noctra theme auto` | hell und dunkel mit dem System |
| `noctra theme new` | eigenes Theme gestalten, Noctra prüft den Kontrast |
| `noctra motion on` / `noctra motion off` | Animationen ein- oder ausschalten |
| `noctra dash` / `noctra cat` | Live-Dashboard mit allen Gadgets / nur die Katze, im ganzen Fenster |
| `noctra gadgets` / `noctra gadgets city Hamburg` | Gadgets ein- und ausschalten / Ort für das Wetter |
| `noctra focus 25` / `noctra focus stop` | Fokus-Timer mit Benachrichtigung am Ende |
| `noctra todo Text` / `noctra todo done 1` | Aufgabe notieren / erledigen |
| `noctra agenda` / `noctra agenda add` | die Termine der nächsten zwei Wochen / Kalender hinzufügen |
| `noctra status` / `noctra status add besitzer/projekt` | Zustand deiner Webseiten und deiner CI / Webseite oder GitHub-Projekt überwachen |
| `noctra gadgets new kaffee` / `noctra gadgets test kaffee` | ein eigenes Gadget anlegen / ausprobieren |
| `noctra notify 30` / `noctra notify off` | Benachrichtigung ab 30 Sekunden Laufzeit / ausschalten |
| `noctra lang` | Sprache wechseln |
| `noctra stack` / `noctra stack rust` | Programmiersprachen zeigen und hinzufügen |
| `noctra keys` | Tastenkürzel |
| `noctra doctor` / `noctra doctor --fix` | Installation prüfen / gefundene Fehler gleich beheben |
| `noctra bench` | Startzeit der Shell messen |
| `noctra install` | Einrichtung ergänzen oder reparieren, Optionen mit `--help` |
| `noctra update` | neue Version holen und installieren |
| `noctra restore` | Sicherungen auflisten und zurückspielen |
| `noctra uninstall` | aus deiner Konfiguration entfernen |

## Projekte starten und anlegen

`noctra run`, kurz `nr`, zeigt alles, was das Projekt kann, und führt deine Wahl aus. Mit Namen geht es direkt: `nr test` startet je nach
Projekt zum Beispiel `pnpm run test`, `cargo test` oder `php artisan test`. Was dahinter steht, hängst du einfach an: `nr test --watch`.
Den richtigen Paketmanager erkennt Noctra an der Lock-Datei. Aufgaben aus `package.json`, `composer.json`, `justfile` und `Makefile` sind dabei.
Die Liste liest nur Dateien, Code des Projekts läuft erst, wenn du eine Aufgabe wählst.

`noctra new` legt ein Projekt mit der offiziellen Vorlage des Frameworks an, dazu Git und die Version der Sprache in `mise.toml`. Fehlt die
Sprache, bietet Noctra an, sie einzurichten. Es landet im ersten Projektordner, meist `~/Projects`. Die Vorlagen kommen aus dem Internet.
Ein frisches Next.js-Projekt startest du mit `nr dev`, denn `nr start` erwartet dort zuerst `nr build`.

## Geheimnisse und .env

Ein Projekt braucht oft Passwörter und Schlüssel. Mit Noctra können sie im Schlüsselbund des Systems liegen statt in einer lesbaren Datei, und `noctra run` gibt sie dem Programm beim Start mit. Eine `.env`-Datei funktioniert weiter, allein oder zusammen mit dem Schlüsselbund.

| Befehl | Zweck |
|---|---|
| `noctra env` | Namen aller Variablen und woher sie kommen, nie die Werte |
| `noctra env set NAME` | fragt nach dem Wert und speichert ihn, längere so: `noctra env set KEY <key.pem` |
| `noctra env show NAME` / `noctra env remove NAME` | einen Wert zeigen / löschen |
| `noctra env import` / `noctra env export` | `.env` in den Schlüsselbund übernehmen / `.env` aus dem Schlüsselbund schreiben |
| `noctra env file on` / `noctra env file off` | `noctra run` lädt auch `.env` / nicht mehr |
| `noctra env run Befehl` | einen beliebigen Befehl mit den Variablen starten |
| `noctra env copy Ordner` | aus einem anderen Projekt übernehmen, etwa nach dem Verschieben des Ordners |
| `noctra env list` / `noctra env clear` | alle Projekte mit Variablen / die dieses Projekts löschen |

- **.env wie bisher nutzen:** Du musst nichts tun. Die meisten Frameworks lesen die Datei selbst. Für Programme, die das nicht tun, gibt es `noctra env file on`, auch mit anderem Namen: `noctra env file .env.local`.
- **Was gilt:** zuerst, was in der Shell schon gesetzt ist, dann der Schlüsselbund, dann die Datei.
- **Was als Projekt zählt:** der Ordner mit `.git`, ohne Git der Ordner, in dem du die Variablen gespeichert hast, mit allem darunter. Liegt später ein anderes Projekt an derselben Stelle, fragt Noctra vorher.
- **Übernehmen:** Deine Datei bleibt, wie sie ist. Lösche sie selbst, sobald alles ohne sie läuft. Werte mit `$` werden wörtlich übernommen.
- **Grenzen:** Der Schlüsselbund schützt die Werte auf der Festplatte und davor, in Git zu landen. Ein Programm, das du startest, sieht sie, und auch andere Programme unter deinem Konto können einen entsperrten Schlüsselbund fragen. Noctra speichert die Werte nur auf diesem Rechner, `noctra sync` kopiert sie nicht.
- **KI-Agent:** Er bekommt die Variablen nicht, auch nicht über `noctra run`. Selbst ohne sie starten: `NOCTRA_ENV=0 noctra run`.
- **Wo:** GNOME-Schlüsselbund oder KWallet unter Linux, der Schlüsselbund auf dem Mac, von Windows verschlüsselt in WSL. Auf einem Server ohne Schlüsselbund nimmst du `.env`.

## Datenbanken

`noctra db` zeigt Tabellen und Zeilen der Datenbanken eines Projekts. Es liest nur.

| Befehl | Zweck |
|---|---|
| `noctra db` / `noctra db shop.sqlite` | Ansicht öffnen / mit einer bestimmten Datenbank oder Datei |
| `noctra db list` | alle gefundenen Datenbanken |
| `noctra db tables` / `noctra db show orders` | die Tabellen / die ersten Zeilen einer Tabelle |
| `noctra db query "select …"` | eine Frage in SQL, für Skripte mit `--json` oder `--csv`, Zahl der Zeilen mit `--limit 50` |
| `noctra db explain "select …"` | zeigt, wie die Datenbank die Zeilen findet, ohne die Frage zu stellen |

Bei mehreren Datenbanken wählt `--on NAME` eine davon.

- **Was es findet:** SQLite-Dateien im Projekt, Adressen wie `DATABASE_URL` und die `DB_…`-Variablen von Laravel aus Shell, Schlüsselbund und `.env` sowie laufende Container des Projekts mit PostgreSQL, MySQL oder MariaDB.
- **Andere Container:** Sie öffnet Noctra nicht von selbst, nur mit Namen: `noctra db NAME`.
- **Gespeicherte Passwörter der Programme:** `~/.mylogin.cnf` benutzt `noctra db` nicht. Beginnt in `~/.pgpass` eine Zeile mit `*:`, gilt die Datei nicht für andere Server, die eine Datei des Projekts nennt. Zeilen mit festem Host funktionieren, solange es keine solche Zeile gibt.
- **Was es braucht:** nichts für SQLite und für Datenbanken in Docker oder Podman. Für einen Server anderswo muss `psql` oder `mariadb` (oder `mysql`) installiert sein.
- **Tasten:** Pfeile bewegen, Enter zeigt die ganze Zeile, `s` sortiert, `/` sucht in allen Spalten, `d` zeigt den Aufbau, `y` kopiert, `:` fragt in SQL, `?` zeigt alle Tasten, Esc geht zurück.
- **Verweisen folgen:** `↗` markiert Spalten, die auf eine andere Tabelle zeigen. `f` springt dort zur passenden Zeile, in jeder anderen Spalte zeigt es alles, was mit der Zeile verbunden ist, auch Tabellen, die auf sie verweisen, samt Anzahl. Esc führt Schritt für Schritt zurück.
- **Plan:** `x` zeigt, wie die Datenbank die Zeilen findet. Gelb heißt, dass ein Schritt alle Zeilen durchgeht.
- **In eine Datei:** `e` speichert die Ansicht mit Suche und Reihenfolge als CSV oder JSON, je nach Endung des Namens, höchstens 100.000 Zeilen. Vorhandene Dateien bleiben.
- **Verlauf:** Strg+R zeigt frühere Fragen in SQL. Enter fragt noch einmal, → ändert, `*` merkt sich eine dauerhaft, `x` löscht. Sie liegen unverschlüsselt in `~/.local/state/noctra/db`, nur für dich lesbar. Mit einem Leerzeichen am Anfang wird eine Frage nicht gespeichert.
- **Nur lesen:** Noctra nimmt jeweils eine lesende Frage an, bei Servern ohne `;` auch innerhalb von Texten, und weist die Datenbank an, Änderungen abzulehnen. Das schützt vor Versehen. Funktionen der Datenbank mit anderen Wirkungen laufen trotzdem, nimm für wichtige Daten also ein Konto, das nur lesen darf.
- **Grenzen:** Eine Frage endet nach 15 Sekunden. Das Passwort geht über die Umgebung, nie in eine Befehlszeile. Ein Passwort aus Shell oder Schlüsselbund schickt Noctra nicht an eine Adresse, die nur in `.env` steht. SQLite kann seine Hilfsdateien `-wal` und `-shm` neben eine Datenbank legen.

## Server und Container

`noctra ssh web1` verbindet wie `ssh web1`, nur mit Prompt, Farben und Kürzeln von Noctra. Optionen von ssh funktionieren weiter,
zum Beispiel `noctra ssh -p 2222 ich@web1`. Ohne Namen wählst du aus den Servern in `~/.ssh/config`.

- **Auf dem Server:** Noctra installiert nichts und braucht kein Root. Seine Dateien liegen in `~/.cache/noctra-lean`, deine Dateien dort bleiben unverändert.
- **Eigene Einstellungen des Servers** werden zuerst geladen. Eigene für tmux und Vim bleiben, ebenso starship, Oh My Zsh und Powerlevel10k. Jedes andere Prompt ersetzt Noctra, außer du setzt dort `NOCTRA_PROMPT=0`.
- **`local.zsh` wird nie übertragen**, denn darin können Geheimnisse stehen.
- **tmux auf dem Server:** auch dort Strg+A. Bist du schon zu Hause in tmux, drücke Strg+A zweimal für das innere.
- **Mehrere nebeneinander:** `noctra ssh --tiles web1 web2 web3` öffnet sie in einem Fenster von tmux. In der Auswahl markierst du mehrere mit Tab. Strg+A, dann `b` tippt in alle zugleich, solange der Rahmen rot ist. Das geht in jedem geteilten Fenster. Felder, die du danach öffnest, gehören dazu, auch die KI-Seitenleiste.
- **Ein Befehl für alle:** `noctra ssh --run "uptime" web1 web2` führt ihn gleichzeitig aus und zeigt die Antworten geordnet. Der Code ist 1, wenn es auf einem Server nicht klappt. ssh fragt dabei nicht nach Passwörtern, du brauchst also einen Schlüssel.
- **Was läuft dort:** `noctra ssh --look web1`, in der Auswahl Strg+O, zeigt Last, Speicher und Platte, dazu deine Sitzungen von tmux und screen und die laufenden Container. Enter öffnet, was du wählst. Container siehst du, wenn dein Benutzer dort Docker oder Podman ohne Root benutzen darf.
- **Entfernen:** `noctra ssh --clean web1`
- **Klappt es nicht**, etwa mit einer eingeschränkten Shell, nimm dort einfach `ssh`.

`noctra container` macht dasselbe für laufende Container von Podman und Docker. In Containern ohne bash und zsh, etwa Alpine, ist der Prompt einfacher.

Für Dev-Container trägst du Noctra in VS Code als Dotfiles ein. Jeder neue Dev-Container startet dann mit Prompt, Farben und Kürzeln:

```json
"dotfiles.repository": "alfavers/noctra"
```

## Internet-Test

`noctra speed` misst in etwa 20 Sekunden Download, Upload und wie schnell eine Antwort kommt.

- **Die Note** von A+ bis F zeigt, wie viel länger Antworten dauern, während die Leitung voll ist. Eine schlechte Note erklärt, warum Videoanrufe stocken, obwohl die Leitung schnell ist. Oft hilft SQM oder QoS im Router.
- **Früher:** `noctra speed history` zeigt den Verlauf, `noctra speed history clear` löscht ihn. Für Skripte gibt es `--json`.
- **Gegenstelle** ist der öffentliche Messdienst von Cloudflare. Er sieht deine IP-Adresse wie jede Webseite. Noctra misst nur, wenn du den Befehl startest, und die Ergebnisse bleiben auf deinem Rechner.
- **Datenmenge:** Je schneller die Leitung, desto mehr. 500 Mbit/s brauchen je Richtung rund 250 MB, mehr als 4 GB je Richtung werden es nicht. Nimm ihn also nicht über ein knappes Handyvolumen.
- **Nicht zu oft:** Cloudflare begrenzt, wie viel eine Adresse abrufen darf. Nach großen Messungen kann eine Pause von bis zu einer Stunde nötig sein, Noctra nennt sie dann.
- **Grenzen:** Ein Proxy wird nicht benutzt, und andere Downloads zur selben Zeit verfälschen das Ergebnis.

## Szenen und Bildschirmschoner

`noctra scene` füllt das Fenster mit einer kleinen Welt, die auf die Maus reagiert:

| Szene | Maus | Klick |
|---|---|---|
| `pond` Koi-Teich | macht Wellen | Futter, die Koi kommen |
| `space` Sternenflug | lenkt | Sprung |
| `fire` Lagerfeuer | ist der Wind | Funken |
| `fireworks` Feuerwerk | – | schickt eine Rakete dorthin |
| `aurora` Nordlicht | Glühwürmchen folgen ihr | Sternschnuppe |
| `code` Code-Regen | hält die Zeichen auf Abstand | schickt einen Ring hindurch |

- **Tasten:** ← und → wechseln die Szene, 1 bis 6 wählen direkt, Leertaste klickt an einer zufälligen Stelle, `q` beendet.
- **Bildschirmschoner:** `noctra scene saver 10` startet nach 10 Minuten ohne Eingabe eine zufällige Szene, `noctra scene saver off` schaltet ihn aus. Anfangs ist er aus. Jede Taste und jede Mausbewegung beendet ihn. Programme laufen dahinter weiter. Eine eigene Sperre in tmux oder ein eigenes `TMOUT` in zsh bleibt, dann startet er dort nicht.
- **Keine Sperre:** Er fragt nach keinem Passwort. Zum Sperren ist dein System da.
- **Wo er startet:** in tmux immer, sonst nur, wenn die Shell auf einen Befehl wartet. Neue Einstellungen gelten außerhalb von tmux in neuen Fenstern.
- **Farben** kommen aus deinem Theme. Sind die Animationen aus (`noctra motion off`), steht ein ruhiges Bild da. Im Akkubetrieb und über SSH gibt es weniger Bilder je Sekunde.

## Bewegter Hintergrund

`noctra backdrop` legt ein bewegtes Bild hinter den Text, in den Farben deines Themes: `aurora` Nordlicht, `space` Sternennebel, `pond` Wasser, `snow` Schnee, `embers` Glut.

- **Einstellen:** `noctra backdrop` öffnet eine Auswahl, das Fenster zeigt sie sofort. Direkt geht `noctra backdrop space soft`, die Stärken sind `soft`, `normal` und `strong`. `noctra backdrop off` schaltet ab. Anfangs ist er aus.
- **Wo es geht:** in kitty ab 0.49 und in Ghostty, auch mit tmux und Neovim darin. Ghostty liest die Einstellung mit Strg+Umschalt+, neu ein, auf dem Mac mit Cmd+Umschalt+,. Andere Terminals wie Ptyxis oder das GNOME Terminal können das nicht, dort gibt es `noctra scene`.
- **Last:** Die Grafikkarte zeichnet. In kitty bewegt sich das Bild nur, solange du in dem Fenster arbeitest oder ein Programm dort etwas ausgibt, danach steht es und braucht nichts. Im Akkubetrieb kostet es Laufzeit, dann besser `off`.
- **Lesbarkeit:** Die Helligkeit hat eine feste Obergrenze, Text, Leisten und Auswahl bleiben unverändert. Blasse Kommentare sind mit `soft` am besten zu lesen, mit `strong` am schlechtesten. Mit `noctra motion off` ist es ein stehendes Bild.

## Mehrere Rechner

`noctra sync` hält Theme, Sprache, Name, Programmiersprachen, KI-Modell, `local.zsh` und die Einstellungen von yazi und btop auf allen Rechnern gleich.

1. **Erster Rechner:** `noctra sync`. Bist du bei GitHub mit `gh` angemeldet, legt Noctra dort das private Repository `noctra-sync` an. Sonst: `noctra sync setup` mit der Adresse eines leeren Git-Repositorys.
2. **Schlüssel:** `noctra sync key` zeigt ihn. Bewahre ihn im Passwortmanager auf. Ohne ihn kann niemand die Daten lesen, auch du nicht.
3. **Weiterer Rechner:** auch dort `noctra sync`, dann den Schlüssel einfügen.

Danach genügt auf jedem Rechner `noctra sync`, wenn du etwas geändert hast.

- **Verschlüsselt:** `age` verschlüsselt alles auf deinem Rechner. Im Repository liegt nur eine unlesbare Datei.
- **Weitere Dateien:** `noctra sync add ~/.gitconfig` nimmt Dateien oder Ordner aus deinem Home-Ordner auf, `noctra sync remove` nimmt sie heraus.
- **Nie dabei** sind die KI-Schlüssel und das Gedächtnis der KI. Typische Dateien mit privaten Schlüsseln und Passwörtern lässt Noctra auch in aufgenommenen Ordnern aus. Passwörter in anderen Dateien erkennt es nicht.
- **Auf zwei Rechnern geändert:** Noctra zeigt den Unterschied und fragt. Alles Überschriebene findest du mit `noctra restore`.
- **Löschen:** Löschst du eine abgeglichene Datei oder ein Theme, fragt der nächste `noctra sync`, ob sie auch auf den anderen Rechnern verschwinden soll. Bei Nein kommt sie zurück. Hat ein anderer Rechner sie inzwischen geändert, bleibt sie. Gelöschtes findest du dort mit `noctra restore`. Alle Rechner brauchen dafür Noctra 1.28. Fehlt etwas nur, weil eine Platte nicht angeschlossen ist, brich mit Strg+C ab. Mit `noctra sync remove` nimmst du einen Eintrag ganz aus dem Abgleich, die Dateien bleiben dann auf jedem Rechner liegen.
- **Beenden:** `noctra sync off`

## Eigenes Theme

`noctra theme new` öffnet einen Assistenten. Du wählst Hintergrund und Akzent, Noctra findet die übrigen Farben. Ein Bild zeigt beim Ändern Prompt, Code und Diff, und neben jeder Farbe steht ihr Kontrast.

- **Lesbar:** Text braucht auf dem Hintergrund einen Kontrast von 7:1, die anderen Farben 4,5:1. ✗ zeigt, was schlecht lesbar ist, `f` repariert es mit der kleinstmöglichen Änderung. **Kontrast: hoch** verlangt bei allen Farben 7:1 (WCAG AAA), auf Markierungen und hervorgehobenen Wörtern 4,5:1.
- **Tasten:** ←→ ändert, `+` `-` für Helligkeit, `<` `>` für Kraft, Enter nimmt eine Farbe wie `#7fb0ff`, `z` würfelt, `u` geht zurück, `s` speichert.
- **Aus einem anderen Terminal:** `noctra theme import Dracula.conf` liest Themes von kitty, Ghostty und Windows Terminal (JSON).
- **Ohne Fragen:** `noctra theme new meer --background '#0a1a20' --accent '#ff9966'`, auch mit `--light`, `--soft`, `--strong` oder `--contrast`.
- **Prüfen:** `noctra theme check meer` listet den Kontrast aller Farben auf, `--fix` repariert sie. Dazu gibt es `noctra theme edit meer` und `noctra theme remove meer`.
- **Weitergeben:** Ein Theme ist die Datei `~/.config/noctra/themes/meer.theme`. Sie enthält nur Farben, nichts darin wird ausgeführt. `noctra sync` nimmt sie auf deine anderen Rechner mit. Löschst du ein Theme, fragt der nächste Abgleich, ob es auch dort verschwinden soll.

## Hell, dunkel und hoher Kontrast

`noctra theme auto` wechselt das Theme mit dem System zwischen hell und dunkel. Ist dein jetziges Theme dunkel, bleibt es für dunkel, ein helles bleibt für hell.
Beide auf einmal wählst du so: `noctra theme auto dawn velvet`. Ein festes Theme wie `noctra theme night` beendet den Wechsel.

- **Hoher Kontrast:** `contrast-dark` und `contrast-light`. Jede Textfarbe erreicht auf dem Hintergrund und in geänderten Zeilen mindestens 7:1 (WCAG AAA). Hervorgehobene Wörter und Markierungen haben mindestens 4,5:1.
- **Kontrast im System eingeschaltet:** Mit `auto` nimmt Noctra dann von selbst die Kontrast-Themes.
- **Offene Fenster:** tmux, Neovim und kitty wechseln sofort, offene Shells bei der nächsten Eingabezeile.
- **So funktioniert es:** Linux und macOS melden den Wechsel über einen kleinen Dienst, den `auto` einrichtet. In WSL und ohne Dienst sieht Noctra beim Öffnen einer Shell nach.

## Programmiersprachen

`noctra stack` zeigt und ergänzt Umgebungen. Für eine andere Version in einem Projekt dort `mise use node@24` ausführen.
Die Version wird in `mise.toml` festgehalten und beim Betreten des Ordners aktiv.

| Umgebung | Enthält |
|---|---|
| `node`, `deno` | JavaScript und TypeScript, mit pnpm und Bun oder Deno |
| `python`, `ruby`, `php` | Python, Ruby, PHP mit Composer |
| `go`, `rust`, `zig`, `cpp` | Go, Rust, Zig, CMake und Ninja für C und C++. Den C-Compiler bringt das System mit |
| `java`, `kotlin`, `dotnet`, `swift` | Java, Kotlin mit Gradle, .NET mit C#, Swift |
| `flutter` | Flutter und Dart |
| `infra`, `cloud` | OpenTofu und Helm, kubectl, k9s und lazydocker |

Neovim richtet Sprachserver und Syntaxfarben dazu selbst ein. Frameworks erkennt es an der `package.json`: Vue, Nuxt, Svelte, Astro,
Angular, Tailwind CSS, Prisma, GraphQL und Biome. Ihr Sprachserver kommt beim ersten Projekt, dem du vertraust. React, Next.js, Django,
Laravel, Rails und Spring laufen über den Sprachserver ihrer Sprache. Leertaste, dann `cf` formatiert mit dem Prettier des Projekts, sonst mit Biome, Ruff oder dem Sprachserver.

## Animationen

In jedem Terminal: ein Licht über dem Logo beim Öffnen und im Menü, Bewegung in Neovim und die Anzeige der KI. Die Cursor-Spur kann nur kitty.
`noctra motion off` schaltet alles ab, `noctra motion on` wieder ein.
Ohne eigene Wahl gilt die Einstellung deines Systems für weniger Bewegung. Offene Neovim-Fenster folgen sofort.

## Gadgets

`noctra dash` oder Strg+A, dann `i` öffnet das Dashboard: Uhr, Wetter, Prozessor, Arbeitsspeicher, Netzwerk, Grafikkarte, Akku, Speicherplatz, Fokus, Aufgaben, Musik, deine Commits, Kalender, fleißige Programme, Container, Weltuhr und GitHub. Kleine Werte stehen auch oben in tmux und unter der Begrüßung.

Dort wohnt eine Katze. Sie rennt, wenn der Prozessor viel zu tun hat, tanzt zu Musik, arbeitet im Fokus mit, schläft nachts, wird bei leerem Akku müde und springt nach einem Commit. Hinter ihr siehst du das echte Wetter deines Orts mit Regen, Schnee, Nebel oder Gewitter, ohne Ort die Jahreszeit.

- **Ein und aus:** `noctra gadgets` zeigt alle zum Umschalten, im Dashboard die Taste `e`. Direkt geht es mit `noctra gadgets off cat media`, `noctra gadgets bar off` für tmux, `noctra gadgets welcome off` für die Begrüßung und `noctra gadgets off` für alles.
- **Fein oder sparsam:** `noctra gadgets quality high` zeichnet Katze und Himmel mit doppelter Auflösung und flüssiger, `eco` mit größeren Punkten und weniger Rechenzeit. `auto` nimmt fein, auf Akku und über SSH sparsam. Im Dashboard wechselt die Taste `h`.
- **Wetter:** erst nach `noctra gadgets city Hamburg`. Open-Meteo.com erhält dann den Namen für die Suche und danach nur die auf etwa einen Kilometer gerundete Position. `noctra gadgets city off` löscht sie, `noctra gadgets unit f` zeigt Fahrenheit. Wetterdaten: Open-Meteo.com, CC BY 4.0.
- **Termine:** `noctra agenda add` fragt nach einer Kalenderdatei, einem Ordner mit solchen Dateien oder der privaten Adresse eines Kalenders (iCal, `https://…`), wie Google, Outlook, iCloud und Nextcloud sie anbieten. Noctra liest sie alle 15 Minuten und ändert nie etwas daran. Die Adresse ist wie ein Passwort: Sie bleibt in `~/.config/noctra/calendars.txt`, nur du kannst diese Datei lesen, und `noctra sync` lässt sie aus. tmux zeigt nur die Uhrzeit des nächsten Termins, nie den Titel.
- **GitHub:** ist anfangs aus. `noctra gadgets on github` zeigt offene Pull Requests über dein angemeldetes `gh`.
- **Status:** `noctra status add example.com` überwacht eine Webseite, `noctra status add besitzer/projekt` die CI eines GitHub-Projekts über dein angemeldetes `gh`, auch wenn die CI woanders läuft und GitHub nur das Ergebnis meldet. Noctra fragt alle 5 Minuten, solange tmux mit seiner Leiste oder das Dashboard offen ist. Fällt etwas aus, sieht es ein zweites Mal nach, bevor eine Benachrichtigung kommt, und meldet sich wieder, wenn es läuft. Die Karte warnt auch 14 Tage, bevor ein Zertifikat endet. `noctra status` endet mit Code 1, wenn etwas gestört ist, und mit 3, wenn es sich nicht feststellen lässt, das ist praktisch für Skripte. Die Adressen bleiben in `~/.config/noctra/status.txt` auf diesem Rechner.
- **Weltuhr:** `noctra gadgets world America/New_York Asia/Tokyo`.
- Alle anderen Werte bleiben auf deinem Rechner. Manches gibt es nicht überall: Musik nur unter Linux, die Temperatur des Prozessors nicht unter macOS.
- Die Gadgets brauchen `python3`. Mit `noctra motion off` steht das Bild still.

## Eigene Gadgets

`noctra gadgets new kaffee` legt ein kleines Programm in `~/.config/noctra/gadgets` an, `noctra gadgets test kaffee` startet es und zeigt die Karte und alle Fehler. Die Programmiersprache ist egal.

- Was es ausgibt, wird zur Karte. Die erste Zeile ist auch der kurze Text für tmux und die Begrüßung. Ein Tabulator schiebt den Rest einer Zeile nach rechts.
- `:green Text` färbt eine Zeile (red, orange, yellow, green, cyan, blue, purple, pink, muted), `:bar 70` zeichnet einen Balken in Prozent, `:graph 1 4 2 8` eine Kurve.
- Kommentare am Anfang der Datei legen fest, wie es erscheint: `noctra-title`, `noctra-icon`, `noctra-every` (`30s`, `5m`, `1h`), `noctra-bar: on` für tmux und `noctra-greeting: on` für die Begrüßung.
- So ein Programm läuft mit deinen Rechten, nimm also nur, was du kennst. Noctra startet nur Programme, die dir gehören und die niemand sonst ändern kann, und bricht sie nach 20 Sekunden ab. `noctra sync` kopiert sie nicht.
- Ohne Ausgabe gibt es keine Karte. `noctra gadgets off kaffee` schaltet es aus, und ein offenes Dashboard findet ein neues Gadget nach einem Neustart.

## Benachrichtigungen

Hat ein Befehl länger als 20 Sekunden gedauert und sein Fenster ist gerade nicht im Blick, meldet Noctra, dass er fertig oder fehlgeschlagen ist. `noctra notify 60` ändert die Zeit, `noctra notify off` schaltet es aus, `noctra notify test` schickt eine zur Probe.

- Genannt wird nur das Programm, zum Beispiel `just test`, nie Optionen, Dateinamen oder was danach kommt.
- Editoren, `ssh`, `less` und andere Programme, in denen du arbeitest, bleiben still, ebenso alles, was du mit Strg+C beendest. Weitere: `NOCTRA_QUIET=(name)` in `~/.config/noctra/local.zsh`.
- Über SSH zeigt dein eigenes Terminal sie an: kitty, Foot, iTerm2, Ghostty und WezTerm können das.
- Verrät ein Terminal nicht, ob sein Fenster vorne ist, kommt die Benachrichtigung immer. Auf dem Mac sieht Noctra dann nach, welches Programm vorne ist.

## Terminals

Noctra richtet jedes dieser Terminals ein, das es bei `noctra install` findet. Später installiert? `noctra install --config-only`.

| Terminal | Nach der Einrichtung |
|---|---|
| kitty | nichts zu tun |
| iTerm2 | die Einrichtung bietet **Noctra** als Standard an, später geht das mit `noctra doctor --fix`. Danach iTerm2 neu starten. Deine Profile bleiben unverändert |
| Ghostty | Offene Tabs folgen dem Theme bei der nächsten Eingabezeile, außer in tmux oder mit eigenen Farben. Sonst Konfiguration neu laden: Strg+Umschalt+, auf Linux, Cmd+Umschalt+, auf macOS |
| WezTerm, Alacritty | nichts zu tun, Theme-Wechsel wirken sofort |
| GNOME Terminal | die Einrichtung bietet an, **Noctra** zum Standard zu machen, später geht das mit `noctra doctor --fix`. Theme-Wechsel wirken sofort |
| Ptyxis (Fedora), nicht als Flatpak | wie GNOME Terminal, dazu stellt Noctra die Schrift um. Sie gilt in Ptyxis für alle Profile |
| Foot, Terminator | nichts zu tun, neue Fenster nutzen Noctra. Hast du Terminator schon eingerichtet, wählst du **Noctra** mit der rechten Maustaste unter Profile |
| Konsole, Tilix, COSMIC Terminal | im jeweiligen Terminal `noctra doctor --fix` ausführen, dann neuer Tab. Konsole zeigt ein neues Theme erst nach einem Neustart |
| Xfce Terminal ab 1.1 | wie Konsole. Es kennt keine Profile, deshalb ändert Noctra die Einstellungen selbst und stellt sie bei der Deinstallation zurück |
| Terminal von macOS | wie iTerm2, aber ohne Neustart, wenn du die Einrichtung in diesem Terminal ausführst. Ab macOS 26, ältere zeigen nicht alle Farben. Terminal behält die Farben eines geladenen Profils. Änderst du ein eigenes Theme, bietet Noctra an, es neu zu laden. Von Hand: erst das Profil in den Einstellungen löschen, dann die Datei öffnen, sonst entsteht ein zweites Profil mit einer 1 am Namen. Offene Fenster wechseln dabei zum Standardprofil |
| Windows Terminal | neu starten und in der Profilliste **Noctra (Ubuntu)** öffnen, siehe unten |

Hast du für WezTerm oder in Alacritty den Abschnitt `[general]` schon selbst angelegt, zeigt die Einrichtung die Zeile, die du
ergänzen musst. Eine alte `alacritty.yml` wandelst du vorher mit `alacritty migrate` um. In diesen Terminals öffnet Strg+Umschalt+I die KI als Seitenleiste, in schmalen Fenstern unter 110 Spalten im ganzen Fenster.
In Foot geht beides, in den übrigen Terminals von Linux und in Windows Terminal nimmst du dafür Alt+I, im Terminal von macOS `noctra ai side`. Außerhalb von tmux öffnet Noctra dafür eine tmux-Sitzung, die mit der Shell endet.
Auf einem Mac sind iTerm2, Ghostty, WezTerm, kitty und das Terminal unter macOS 27 mit Apple Silicon geprüft.

### Windows Terminal mit WSL 2

Noctra läuft in WSL. Fehlt es noch, öffne PowerShell als Administrator, führe `wsl --install -d Ubuntu` aus und starte Windows neu.
Danach in PowerShell, ohne Administratorrechte:

```powershell
irm https://raw.githubusercontent.com/alfavers/noctra/main/install.ps1 -OutFile install.ps1
powershell -ExecutionPolicy Bypass -File .\install.ps1
```

Die erste Zeile lädt nur das Skript, du kannst es vorher lesen. `Bypass` gilt nur für diesen einen Aufruf. Bist du schon in WSL, reicht dort die normale Installation.

- **Schrift:** Fehlt sie nach dem Neustart von Windows Terminal, melde dich einmal bei Windows ab und wieder an.
- **KI-Seitenleiste:** Alt+I, in tmux auch Strg+A, dann a.
- **Zwischenablage:** `y` in Neovim kopiert nach Windows, Strg+Umschalt+V fügt aus Windows ein.
- **API-Schlüssel:** Windows verschlüsselt sie für deinen Windows-Benutzer. Sie liegen in `~/.config/noctra/keys`.
- **Auto-Modus:** Befehle fragen in WSL weiterhin, die Sandbox ist dort noch nicht freigegeben.

Dieser Weg ist noch nicht auf einem echten Windows-Rechner geprüft.

## KI

`noctra ai setup` richtet den Anbieter ein, `noctra ai` startet das Gespräch, `noctra ai "Frage"` stellt eine einzelne Aufgabe.
Antworten erscheinen absatzweise, während sie entstehen. Strg+C hält den Agenten an. `noctra ai forget` löscht die gespeicherten Schlüssel.

**Ollama:** `noctra ai setup ollama` nutzt ein Modell auf deinem eigenen Rechner, ohne Schlüssel und ohne Kosten. Dein Code und deine
Fragen bleiben dort. Installiere Ollama von ollama.com und lade ein Modell, das Werkzeuge benutzen kann, zum Beispiel `ollama pull qwen3:8b`.
Die Einrichtung bietet nur passende Modelle an und keine, die Ollama in seiner Cloud ausführt. Kleine Modelle machen mehr Fehler als die
großen der Anbieter, sieh dir ihre Änderungen also genau an. Ohne Grafikkarte kann eine Antwort Minuten dauern. Noctra nutzt einen Kontext
von 32.768 Tokens, `OLLAMA_CONTEXT_LENGTH=65536` erlaubt längere Gespräche und braucht mehr Arbeitsspeicher. Der Agent braucht ein Modell mit mindestens 8.192.
`OLLAMA_HOST` nennt eine andere Adresse. Ist es ein anderer Rechner, braucht er https, und dein Code geht dorthin.

**Seitenleiste:** Strg+Umschalt+I oder Alt+I öffnet und schließt sie, in tmux auch Strg+A und dann a. `noctra ai side`
macht dasselbe. Der Agent arbeitet weiter, wenn sie zu ist, erst `/exit` beendet ihn. Jedes Projekt hat sein eigenes Gespräch.

| Im Gespräch | Wirkung |
|---|---|
| `/auto` | Auto-Modus an und aus |
| `/until Befehl` | arbeiten, bis dieser Befehl durchläuft; `/until off` beendet das |
| `/undo` | Dateiänderungen der letzten Aufgabe zurücknehmen |
| `/compact` | Gespräch zusammenfassen; dahinter kann stehen, was wichtig ist |
| `/sessions` | alle Gespräche dieses Projekts mit Nummer, Datum und Modell zeigen |
| `/resume [Nr.]` | letztes oder gewähltes Gespräch fortsetzen, Anbieter und Modell müssen gleich sein |
| `/rename [Nr.] Name` | dieses oder gewähltes Gespräch umbenennen |
| `/delete Nr.` | Gespräch nach Rückfrage endgültig löschen |
| `/memory` | Erinnerungen zeigen |
| `/remember Text` | für dieses Projekt merken, mit `user:` davor für alle Projekte |
| `/forget 2` | Erinnerung 2 entfernen |
| `/new`, `/help`, `/exit` | neues Gespräch, Hilfe, beenden |

**Auto-Modus:** Der Agent speichert Änderungen ohne Rückfrage. Befehle laufen in einer Sandbox ohne Netz auf einer Kopie-Ansicht
des Projekts, danach werden die geänderten Dateien übernommen. `/undo` nimmt auch sie zurück. Weiter gefragt wirst du

- bei Dateien, die von selbst Programme starten, zum Beispiel `mise.toml`, Git-Hooks oder Dotfiles,
- bei mehr als 2000 geänderten Dateien oder 100 MB auf einmal,
- wenn ein Befehl in der Sandbox scheitert oder mehr braucht, zum Beispiel `npm install` oder `git commit`. Dann wird nichts von
  ihm übernommen, und du entscheidest, ob er normal laufen darf.

Die Sandbox braucht Linux und Bubblewrap ab 0.11. Ohne sie, auch auf macOS, fragt jeder Befehl. Code, den der Agent geschrieben
hat, läuft mit deinen Rechten, sobald du oder eines deiner Programme ihn startet, zum Beispiel ein Editor oder ein Dienst, der
Dateien beobachtet. Sieh dir die Änderungen vorher mit `gd` an.

**Gedächtnis:** Der Agent schlägt vor, was er sich merken möchte, und speichert nur nach deiner Zustimmung. Die Einträge sind
lesbare Dateien in `~/.config/noctra/memory`. Passwörter und Schlüssel gehören nicht hinein.

**Lange Gespräche** fasst der Agent von selbst zusammen. Nach jeder Antwort steht, wie voll der Kontext ist. Alle Gespräche
liegen unverschlüsselt in `~/.local/state/noctra/ai`.

### Arbeiten, bis es wirklich läuft

`noctra ai until "just test"` lässt die KI in Runden arbeiten: ändern, prüfen, nachbessern. Eine Aufgabe kannst du anhängen: `noctra ai until "just test" "Füge eine Suche hinzu"`. Im Gespräch geht dasselbe mit `/until just test`, danach gilt es für jede weitere Aufgabe.

- **Noctra prüft selbst:** Den Befehl startet Noctra, nicht die KI. Nur sein Ergebnis beendet die Arbeit, nicht ihre Aussage.
- **Grenzen:** Nach 8 Runden ist Schluss, ebenso, wenn die KI nichts mehr ändert. `/undo` nimmt die Änderungen aller Runden auf einmal zurück.
- **Zustimmung:** Änderungen fragen wie immer nach, mit `a` erlaubst du alle. Die Prüfung läuft in der Sandbox, denn die KI kann geschrieben haben, was dort startet. Kommt sie nicht durch oder gibt es keine Sandbox, fragt Noctra einmal, ob dieser Befehl normal laufen darf.
- **Geänderte Tests:** Hat die KI auch Tests geändert, steht es am Ende dabei. Sieh sie dir an, denn ein Test lässt sich auch bestehen, indem man ihn abschwächt.
- **Kosten:** Jede Runde ist eine neue Anfrage an deinen Anbieter.

Auch ohne `/until` steht nach jeder Aufgabe mit Änderungen, welcher Befehl danach zuletzt erfolgreich lief, oder dass die Änderungen ungeprüft sind. Was ein normal erlaubter Befehl selbst an Dateien ändert oder löscht, zählt Noctra nicht mit.

## Anpassen

| Was | Wo |
|---|---|
| Aliase, Variablen, eigene Funktionen | `~/.config/noctra/local.zsh` |
| Weitere Projektordner | `projects=/home/ich/Projects:/srv/code` in `~/.config/noctra/settings.conf` |
| kitty, tmux, Git | in der jeweiligen Datei unterhalb des Noctra-Blocks |
| yazi | `~/.config/noctra/yazi/yazi.toml`; Plugins mit `ya pkg` bleiben erhalten |
| Begrüßung ausschalten | `export NOCTRA_WELCOME=0` in `~/.zshenv` |

Eigene Konfigurationen für Neovim, yazi, btop und Lazygit haben Vorrang vor denen von Noctra.

## Wenn etwas klemmt

| Problem | Lösung |
|---|---|
| Unklarer Fehler | `noctra doctor` nennt Ursache und Befehl |
| Symbole erscheinen als Kästchen | Schrift *JetBrainsMono Nerd Font* im Terminal wählen; in kitty ist sie eingestellt |
| Alte Datei zurückholen | `noctra restore` |
| Shell startet langsam | `noctra bench`, danach `local.zsh` prüfen |
