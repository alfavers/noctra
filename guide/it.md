## start · Primi passi

1. `noctra` apre il menu, `noctra help` elenca tutti i comandi.
2. `p` sceglie un progetto e lo apre in tmux con le finestre *code*, *shell* e *git*.
3. **Ctrl+A**, poi **d** esce dal progetto. Tutto continua a girare, `p` ti riporta lì.
4. **Ctrl+Shift+I** o Alt+I apre e chiude l’AI di lato.

Hai dimenticato una scorciatoia? `noctra keys`. Qualcosa si è bloccato? `noctra doctor`.

## shell · Scrivere più in fretta

- **Tab** completa con ricerca e anteprima, **→** accetta il suggerimento in grigio.
- **Ctrl+R** cerca nella cronologia, **Ctrl+T** inserisce un file.
- `z nome` salta a una cartella che visiti spesso, `y` apre il file manager.
- `nr` avvia, testa e compila il tuo progetto, `noctra new` ne crea uno nuovo.
- `noctra env set NOME` mette un segreto del progetto nel portachiavi, `nr` lo passa al programma. I file `.env` continuano a funzionare.
- `noctra db` mostra i database del progetto, in sola lettura: SQLite, e PostgreSQL e MySQL nei container. `f` segue i riferimenti ad altre tabelle.
- `ll`, `la` e `lt` elencano i file, `b file` li mostra a colori, `md file` formatta il Markdown.
- **Alt+A** trasforma "trova i file grandi" in un comando, senza eseguirlo.

## tmux · Progetti e finestre

Ogni scorciatoia inizia con **Ctrl+A**, poi:

- `|` e `-` dividono il riquadro, `h` `j` `k` `l` passano da un riquadro all’altro
- `c` apre una finestra, i tasti da `1` a `9` ne selezionano una
- `p` progetto, `g` Lazygit, `t` shell, `a` AI
- `[` scorre indietro, `v` seleziona, `y` copia

Noctra trova i progetti in `~/Projects` e in cartelle simili.

`noctra ssh` porta il tuo prompt e le tue scorciatoie sui server, `noctra container` nei container.

Ctrl+A, poi `b` scrive in tutte le parti di una finestra insieme, e la cornice diventa rossa. `noctra ssh --tiles web1 web2` apre così più server affiancati.

## git · Git

- `gs` stato, `gd` modifiche, `ga` staging, `gc` commit
- `gcm` fa proporre all’AI un messaggio di commit
- `gl` cronologia, `gsw` cambia branch, `gp` push, `gpl` pull
- `lg` apre Lazygit per tutto il resto

## editor · Neovim

`v file` apre l’editor. La **barra spaziatrice** mostra tutti i comandi dopo una breve attesa. I più importanti:

- Spazio Spazio: trova un file, Spazio `f` `g`: trova testo
- Spazio `e`: albero dei file, Spazio `/`: commenta la riga
- `gd`: vai alla definizione, `K`: documentazione, Spazio `c` `r`: rinomina
- Spazio `t` `t`: test in questo punto, F9: breakpoint, F5: avvia il debug
- **Ctrl+\\**: apri e chiudi il terminale
- Spazio `?`: cerca tra tutti i tasti
- Spazio `w`: salva, Spazio `q`: chiudi

Le tue impostazioni vanno in `~/.config/noctra/nvim.lua`.

## ai · Agente AI

`noctra ai setup` configura Claude, OpenAI, Mistral o un modello sul tuo computer (Ollama). Dopo, `ai` avvia la conversazione nel progetto.

- Scrivi semplicemente cosa ti serve: "Scopri perché il test fallisce."
- Ogni modifica e ogni comando chiede prima conferma. `/auto` lascia lavorare l’agente da solo, `/undo` annulla le modifiche.
- `/remember testo` salva una nota, `/memory` le mostra tutte.
- `/compact` riassume una conversazione lunga, `/resume` riprende l’ultima.
- Ogni conversazione viene salvata: `/sessions` le mostra, `/resume 2` apre, `/rename 2 nome` rinomina, `/delete 2` elimina.

I file che l’agente legge vengono inviati al provider che hai scelto. I file con segreti sono bloccati.

## look · Aspetto e lingua

- `noctra theme` cambia il tema con un’anteprima, `noctra lang` la lingua.
- `noctra theme auto` passa da chiaro a scuro e viceversa con il sistema, `noctra theme contrast-dark` ha un contrasto particolarmente alto.
- `noctra theme new` crea il tuo tema e controlla il contrasto.
- `noctra motion off` disattiva tutte le animazioni, `noctra motion on` le riattiva.
- `noctra dash` apre il pannello con meteo, computer e gatto. `noctra gadgets` attiva o disattiva ogni parte, `noctra gadgets city Roma` sceglie la città.
- `noctra focus 25` misura una sessione di concentrazione, `noctra todo Testo` annota un’attività.
- `noctra agenda add` aggiunge il tuo calendario, `noctra agenda` lo mostra. `noctra notify 30` avvisa quando un comando lungo è finito.
- `noctra status add example.com` controlla un sito o, con `proprietario/progetto`, una CI. `noctra gadgets new caffe` crea un gadget tuo.
- `noctra stack` configura i linguaggi di programmazione.
- Le tue impostazioni Zsh vanno in `~/.config/noctra/local.zsh`.
- `noctra sync` porta le tue impostazioni su altri computer, cifrate.

## trouble · Quando qualcosa non funziona

- `noctra doctor` controlla tutto e indica la soluzione, `noctra doctor --fix` ripara subito.
- Riquadri al posto dei simboli? Scegli il font *JetBrainsMono Nerd Font* nel tuo terminale.
- `noctra install` ripara l’installazione e non tocca le tue impostazioni.
- `noctra restore` recupera un backup, `noctra uninstall` rimuove Noctra.
