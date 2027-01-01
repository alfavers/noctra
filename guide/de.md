## start · Erste Schritte

1. `noctra` öffnet das Menü, `noctra help` zeigt alle Befehle.
2. `p` wählt ein Projekt und öffnet es in tmux mit den Fenstern *code*, *shell* und *git*.
3. **Strg+A**, dann **d** verlässt das Projekt. Alles läuft weiter, `p` bringt dich zurück.
4. **Strg+Umschalt+I** oder Alt+I öffnet und schließt die KI an der Seite.

Kürzel vergessen? `noctra keys`. Etwas klemmt? `noctra doctor`.

## shell · Schneller tippen

- **Tab** ergänzt mit Suche und Vorschau, **→** übernimmt den grauen Vorschlag.
- **Strg+R** durchsucht den Verlauf, **Strg+T** fügt eine Datei ein.
- `z name` springt zu einem häufig besuchten Ordner, `y` öffnet den Dateimanager.
- `nr` startet, testet und baut dein Projekt, `noctra new` legt ein neues an.
- `noctra env set NAME` legt ein Geheimnis des Projekts in den Schlüsselbund, `nr` gibt es dem Programm mit. `.env`-Dateien gehen weiterhin.
- `noctra db` zeigt die Datenbanken des Projekts, nur lesend: SQLite sowie PostgreSQL und MySQL in Containern. `f` folgt Verweisen in andere Tabellen.
- `ll`, `la` und `lt` listen Dateien, `b datei` zeigt sie farbig, `md datei` setzt Markdown.
- **Alt+A** macht aus „große Dateien finden“ einen Befehl, ohne ihn auszuführen.

## tmux · Projekte und Fenster

Jedes Kürzel beginnt mit **Strg+A**, danach:

- `|` und `-` teilen den Bereich, `h` `j` `k` `l` wechseln ihn
- `c` öffnet ein Fenster, `1` bis `9` wählen eines
- `p` Projekt, `g` Lazygit, `t` Shell, `a` KI
- `[` blättert zurück, `v` markiert, `y` kopiert

Projekte findet Noctra in `~/Projects` und ähnlichen Ordnern.

`noctra ssh` bringt Prompt und Kürzel auf Server mit, `noctra container` in Container.

Strg+A, dann `b` tippt in alle Teile eines Fensters zugleich, der Rahmen ist dann rot. `noctra ssh --tiles web1 web2` öffnet mehrere Server so nebeneinander.

## git · Git

- `gs` Status, `gd` Änderungen, `ga` vormerken, `gc` Commit
- `gcm` lässt die KI eine Commit-Nachricht vorschlagen
- `gl` Verlauf, `gsw` Branch wechseln, `gp` Push, `gpl` Pull
- `lg` öffnet Lazygit für alles andere

## editor · Neovim

`v datei` öffnet den Editor. Die **Leertaste** zeigt nach kurzem Warten alle Befehle. Die wichtigsten:

- Leertaste Leertaste: Datei suchen, Leertaste `f` `g`: Text suchen
- Leertaste `e`: Dateibaum, Leertaste `/`: Zeile auskommentieren
- `gd`: zur Definition, `K`: Dokumentation, Leertaste `c` `r`: umbenennen
- Leertaste `t` `t`: Test an dieser Stelle, F9: Haltepunkt, F5: Fehlersuche starten
- **Strg+\\**: Terminal auf und zu
- Leertaste `?`: alle Tasten durchsuchen
- Leertaste `w`: speichern, Leertaste `q`: schließen

Eigene Einstellungen gehören nach `~/.config/noctra/nvim.lua`.

## ai · KI-Agent

`noctra ai setup` richtet Claude, OpenAI, Mistral oder ein Modell auf deinem Rechner (Ollama) ein. Danach startet `ai` das Gespräch im Projekt.

- Schreib einfach, was du brauchst: „Finde heraus, warum der Test fehlschlägt.“
- Jede Änderung und jeder Befehl fragt nach. `/auto` lässt den Agenten selbstständig arbeiten, `/undo` nimmt Änderungen zurück.
- `/remember Text` merkt sich etwas, `/memory` zeigt alles.
- `/compact` fasst ein langes Gespräch zusammen, `/resume` setzt das letzte fort.
- Jedes Gespräch wird gespeichert: `/sessions` zeigt alle, `/resume 2` öffnet, `/rename 2 Name` benennt um, `/delete 2` löscht.

Gelesene Dateien gehen an den gewählten Anbieter. Dateien mit Geheimnissen sind gesperrt.

## look · Aussehen und Sprache

- `noctra theme` wechselt das Theme mit Vorschau, `noctra lang` die Sprache.
- `noctra theme auto` wechselt mit dem System zwischen hell und dunkel, `noctra theme contrast-dark` hat besonders hohen Kontrast.
- `noctra theme new` gestaltet ein eigenes Theme und prüft den Kontrast.
- `noctra motion off` schaltet alle Animationen ab, `noctra motion on` wieder ein.
- `noctra dash` öffnet das Dashboard mit Wetter, Rechner und Katze. `noctra gadgets` schaltet jedes Teil ein und aus, `noctra gadgets city Hamburg` wählt den Ort.
- `noctra focus 25` misst eine Fokuszeit, `noctra todo Text` merkt sich eine Aufgabe.
- `noctra agenda add` holt deinen Kalender dazu, `noctra agenda` zeigt ihn. `noctra notify 30` meldet, wenn ein langer Befehl fertig ist.
- `noctra status add example.com` überwacht eine Webseite oder mit `besitzer/projekt` eine CI. `noctra gadgets new kaffee` legt ein eigenes Gadget an.
- `noctra stack` richtet Programmiersprachen ein.
- Eigene Zsh-Einstellungen gehören nach `~/.config/noctra/local.zsh`.
- `noctra sync` bringt deine Einstellungen verschlüsselt auf andere Rechner.

## trouble · Wenn etwas nicht geht

- `noctra doctor` prüft alles und nennt die Lösung, `noctra doctor --fix` behebt es gleich.
- Kästchen statt Symbolen? Wähle im Terminal die Schrift *JetBrainsMono Nerd Font*.
- `noctra install` repariert die Einrichtung und lässt deine Einstellungen unberührt.
- `noctra restore` spielt eine Sicherung zurück, `noctra uninstall` entfernt Noctra.
