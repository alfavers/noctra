# Manuale – Noctra

[Deutsch](manual.de.md) · [English](manual.en.md) · [Français](manual.fr.md) · [Español](manual.es.md) · Italiano · [Português](manual.pt.md) · [Türkçe](manual.tr.md)

## Il primo giorno

1. Apri kitty. La schermata di benvenuto mostra le scorciatoie più importanti.
2. Digita `noctra` e dai un’occhiata al menu. Contiene anche una breve **guida**.
3. Digita `p` e scegli un progetto. Quelli recenti sono in alto, ● significa: già attivo. tmux si apre con le finestre *code*, *shell* e *git*.
4. Esci dal progetto con **Ctrl+A**, poi **d**. Tutto continua a girare, `p` ti riporta lì.

## Shell

| Input | Effetto |
|---|---|
| Tab | completamento con ricerca e anteprima |
| → | accetta il suggerimento in grigio |
| ↑ | ultimo comando che inizia come quello che hai digitato |
| Ctrl+R | cerca in tutta la cronologia |
| Ctrl+T / Alt+C | inserisci un file / cambia cartella |
| Ctrl+X, Ctrl+E | modifica il comando nell’editor |
| Alt+A | trasforma una descrizione in un comando (AI) |
| `z nome` | salta a una cartella che visiti spesso |
| `y` | file manager; all’uscita la shell ti segue |
| `ll`, `la`, `lt` | elenco, con i file nascosti, ad albero |
| `b file` / `md file` | mostra un file a colori / Markdown formattato |
| `v file` / `btop` | editor / monitor di sistema |
| `mkcd cartella` / `..` / `...` | crea una cartella ed entraci / sali di un livello / di due |

Scorciatoie Git: `g` Git, `gs` stato, `ga` staging, `gd` diff, `gds` diff in staging, `gc` commit, `gcm` commit con proposta dell’AI,
`gl` cronologia, `gp` push, `gpl` pull, `gsw` cambia branch, `lg` Lazygit. `git dft` mostra un diff basato sulla sintassi.

`noctra` e Tab mostra tutti i comandi. Tab completa anche temi, lingue, stack e backup.

## kitty

| Tasti | Effetto |
|---|---|
| Ctrl+Shift+T | nuova scheda nella stessa cartella |
| Ctrl+Shift+Invio | dividi la finestra |
| Ctrl+Shift+Meno / Ctrl+Shift+\ | dividi una sopra l’altra / affiancate |
| Ctrl+Shift+I o Alt+I | apri e chiudi il pannello laterale AI |
| Alt+frecce | passa da una finestra all’altra |
| Ctrl+Shift+Z | ingrandisci la finestra e torna indietro |
| Ctrl+Più / Ctrl+Meno | dimensione del font, Ctrl+0 la reimposta |

## tmux

Ogni scorciatoia inizia con **Ctrl+A**.

| Poi | Effetto |
|---|---|
| `c` / `1`–`9` | nuova finestra / seleziona una finestra |
| <code>&#124;</code> / `-` | dividi affiancati / uno sopra l’altro |
| `h` `j` `k` `l` | passa da un riquadro all’altro, in maiuscolo: ridimensiona |
| `p` / `g` | progetto / Lazygit in sovrimpressione |
| `t` | terminale fluttuante, si apre e si nasconde, resta (`noctra float`) |
| `N` | note del progetto |
| `b` | scrivere in tutti i riquadri insieme |
| `a` | apri e chiudi il pannello laterale AI |
| `i` | pannello con gatto e meteo |
| `[`, poi `v` e `y` | scorri, seleziona, copia |
| `r` | ricarica la configurazione |

## Spazi di lavoro, terminale fluttuante e note

**Dopo un riavvio del computer** tmux è vuoto. Noctra annota ogni minuto dov’eri:

- **Ripristinare:** `noctra project` lo offre come prima voce nella prima mezz’ora. `noctra workspace restore` funziona sempre, `noctra workspace` mostra gli ultimi stati e `noctra workspace restore 2` ne prende uno più vecchio.
- **Cosa torna:** sessioni, finestre, disposizione e cartelle. Neovim, Vim, Helix, Lazygit, Lazydocker, Yazi, btop, htop e k9s ripartono, tutto il resto riceve una shell.
- **Cosa non viene salvato:** ciò che scrivi, ciò che appare e gli argomenti dei programmi. I file restano su questo computer.
- **Disattivare:** `noctra workspace off`. `noctra workspace forget` elimina ciò che è ricordato.

**Terminale fluttuante:** Ctrl+A, poi `t` lo apre sopra la finestra, gli stessi tasti lo nascondono. Ciò che vi gira continua. Ogni sessione ha il suo. `exit` lo termina.

**Note:** Ctrl+A, poi `N` apre le note del progetto nel tuo editor. `noctra note rinnovare il certificato` aggiunge una riga, `noctra note show` mostra tutto. Fuori dai progetti c’è un file comune. Stanno in `~/.local/share/noctra/notes`, non nel repository.

## Neovim

La barra spaziatrice apre dopo una breve attesa una panoramica di tutti i comandi.

| Tasti | Effetto |
|---|---|
| Spazio, Spazio | trova un file |
| Spazio, `f` `g` | trova testo nel progetto |
| Spazio, `f` `b` / `f` `r` | file aperti / recenti |
| Spazio, `f` `s` / `f` `d` | simboli del file / errori e avvisi |
| Spazio, `e` | albero dei file |
| `gd` / `K` | vai alla definizione / documentazione |
| Spazio, `c` `a` / `c` `r` / `c` `f` | azione / rinomina / formatta |
| Spazio, `c` `d` / `g` `l` | messaggio in questo punto / commit |
| Spazio, `g` `g` / `g` `d` / `g` `h` | Lazygit / mostra le modifiche / cronologia di questo punto |
| Spazio, `t` `t` / `t` `f` / `t` `a` | test in questo punto / tutti quelli del file / tutti quelli del progetto |
| Spazio, `t` `l` / `t` `o` / `t` `s` | ripeti l’ultimo test / output / panoramica |
| F9 o Spazio, `d` `b` | imposta e rimuovi un breakpoint, con condizione `d` `B` |
| F5 o Spazio, `d` `c` | avvia il programma nel debugger, poi continua |
| Spazio, `t` `d` | avvia nel debugger il test in questo punto |
| Spazio, `d` `n` / `d` `i` / `d` `o` | riga successiva / entra nella funzione / esci dalla funzione |
| Spazio, `d` `v` / `d` `u` / `d` `x` | valore sotto il cursore / apri e chiudi la vista / termina |
| Spazio, `/` / `x` / `?` | commenta la riga / chiudi il buffer / cerca tra tutti i tasti |
| Spazio, `w` / `q` | salva / chiudi |
| Ctrl+H / J / K / L | passa da una finestra all’altra |
| Ctrl+\ | apri e chiudi il terminale; al suo interno premi due volte Esc per scorrere e copiare |

Le tue impostazioni vanno in `~/.config/noctra/nvim.lua`, per esempio `vim.g.format_on_save = true`.

I language server si installano da soli in background al primo avvio. `:Mason` mostra l’avanzamento.
Quelli per TypeScript, Python, Rust, Go, Java e Dart possono eseguire codice del progetto. Per questo alla prima apertura l’editor
chiede se ti fidi del progetto. `:NoctraTrust` cambia la risposta in sì, `:NoctraTrust!` in no.

### Test e debug

Funziona con JavaScript e TypeScript (Vitest, Jest), Python (pytest, unittest), Go e Rust. ✓ e ✗ appaiono accanto al test, il messaggio nella riga
con l’errore. Quando il programma si ferma, la vista mostra variabili, chiamate, breakpoint e output. La prima volta Noctra scarica il debugger.
Test e programmi vengono eseguiti solo nei progetti di cui ti fidi.
Funzionano anche F10 e F11: riga successiva ed entrata nella funzione. In GNOME Terminal e Ptyxis, F11 passa invece a schermo intero.

## Comandi

| Comando | Funzione |
|---|---|
| `noctra` | apri il menu |
| `noctra help` / `noctra help argomento` | elenca tutti i comandi / guida su un argomento, per esempio `ai` o `git` |
| `noctra guide` | guida con elenco degli argomenti |
| `noctra project`, `p` | scegli un progetto e aprilo in tmux |
| `noctra workspace` / `noctra workspace restore` | mostrare / ripristinare gli spazi di lavoro |
| `noctra note` / `noctra note …` | aprire le note del progetto / aggiungere una riga |
| `noctra run`, `nr` | mostra ed esegui i task del progetto: `nr test`, `nr build`, `nr start` |
| `noctra env` / `noctra env set NOME` | variabili del progetto / mettere un segreto nel portachiavi |
| `noctra db` / `noctra db query SQL` | guardare i database del progetto / interrogare in SQL |
| `noctra new` / `noctra new next shop` | nuovo progetto da un template |
| `noctra ssh` / `noctra ssh web1` | scegli un server / connettiti con Noctra |
| `noctra ssh --tiles web1 web2` / `--run "uptime" web1 web2` / `--look web1` | più server affiancati / un comando per tutti / mostrare cosa è in esecuzione |
| `noctra speed` | misurare la velocità di internet |
| `noctra scene` / `noctra scene saver 10` | scene vive, anche come salvaschermo |
| `noctra backdrop` / `noctra backdrop off` | sfondo in movimento dietro il testo |
| `noctra container` | scegli un container in esecuzione ed entraci con Noctra |
| `noctra sync` / `noctra sync add .gitconfig` | mantieni le stesse impostazioni su altri computer / aggiungi un altro file |
| `noctra ai`, `ai` | agente AI, vedi sotto |
| `noctra ai until "just test"` | l’IA lavora finché il comando riesce |
| `noctra commit`, `gcm` | fai proporre all’AI un messaggio di commit per le modifiche in staging |
| `noctra theme` | cambia il tema con anteprima dal vivo, o direttamente: `noctra theme dawn` |
| `noctra theme auto` | chiaro e scuro con il sistema |
| `noctra theme new` | crea il tuo tema, Noctra controlla il contrasto |
| `noctra motion on` / `noctra motion off` | attiva o disattiva le animazioni |
| `noctra dash` / `noctra cat` | pannello dal vivo con tutti i gadget / solo il gatto, in tutta la finestra |
| `noctra gadgets` / `noctra gadgets city Roma` | attiva o disattiva i gadget / città per il meteo |
| `noctra focus 25` / `noctra focus stop` | timer con una notifica alla fine |
| `noctra todo Text` / `noctra todo done 1` | annota un’attività / segnala come fatta |
| `noctra agenda` / `noctra agenda add` | gli appuntamenti delle prossime due settimane / aggiungere un calendario |
| `noctra status` / `noctra status add proprietario/progetto` | stato dei tuoi siti e della tua CI / controllare un sito o un progetto GitHub |
| `noctra gadgets new caffe` / `noctra gadgets test caffe` | creare un gadget tuo / provarlo |
| `noctra notify 30` / `noctra notify off` | notifica per i comandi oltre i 30 secondi / disattivarla |
| `noctra lang` | cambia la lingua |
| `noctra stack` / `noctra stack rust` | mostra e aggiungi linguaggi di programmazione |
| `noctra keys` | scorciatoie |
| `noctra doctor` / `noctra doctor --fix` | controlla l’installazione / ripara ciò che trova |
| `noctra bench` | misura il tempo di avvio della shell |
| `noctra install` | completa o ripara l’installazione, opzioni con `--help` |
| `noctra update` | scarica e installa la nuova versione |
| `noctra restore` | elenca e ripristina i backup |
| `noctra uninstall` | rimuovilo dalla tua configurazione |

## Avviare e creare progetti

`noctra run`, in breve `nr`, mostra tutto ciò che il progetto sa fare ed esegue quello che scegli. Con un nome parte subito: a seconda del
progetto, `nr test` esegue per esempio `pnpm run test`, `cargo test` o `php artisan test`. Aggiungi semplicemente altri argomenti: `nr test --watch`.
Noctra trova il package manager giusto dal lockfile. Sono inclusi i task di `package.json`, `composer.json`, `justfile` e `Makefile`.
L’elenco legge soltanto i file, il codice del progetto viene eseguito quando scegli un task.

`noctra new` crea un progetto con il template ufficiale del framework, più Git e la versione del linguaggio in `mise.toml`. Se manca il
linguaggio, Noctra propone di configurarlo. Il progetto finisce nella tua prima cartella dei progetti, di solito `~/Projects`. I template arrivano da internet.
Avvia un progetto Next.js appena creato con `nr dev`, perché lì `nr start` richiede prima `nr build`.

## Segreti e .env

Un progetto ha spesso bisogno di password e chiavi. Con Noctra possono restare nel portachiavi del sistema invece che in un file leggibile, e `noctra run` le passa al programma all’avvio. Un file `.env` continua a funzionare, da solo o insieme al portachiavi.

| Comando | Scopo |
|---|---|
| `noctra env` | nomi di tutte le variabili e la loro origine, mai i valori |
| `noctra env set NOME` | chiede il valore e lo salva, quelli lunghi così: `noctra env set KEY <key.pem` |
| `noctra env show NOME` / `noctra env remove NOME` | mostrare un valore / eliminarlo |
| `noctra env import` / `noctra env export` | portare `.env` nel portachiavi / scrivere `.env` dal portachiavi |
| `noctra env file on` / `noctra env file off` | `noctra run` carica anche `.env` / non più |
| `noctra env run comando` | avviare qualsiasi comando con le variabili |
| `noctra env copy cartella` | riprendere da un altro progetto, per esempio dopo aver spostato la cartella |
| `noctra env list` / `noctra env clear` | tutti i progetti con variabili / eliminare quelle di questo progetto |

- **Usare .env come prima:** Non devi fare nulla. La maggior parte dei framework legge il file da sola. Per i programmi che non lo fanno c’è `noctra env file on`, anche con un altro nome: `noctra env file .env.local`.
- **Che cosa prevale:** prima ciò che è già impostato nella shell, poi il portachiavi, poi il file.
- **Che cosa conta come progetto:** la cartella con `.git`, senza Git la cartella in cui hai salvato le variabili, con tutto ciò che contiene. Se più tardi nello stesso posto c’è un altro progetto, Noctra chiede prima.
- **Importare:** Il tuo file resta com’è. Eliminalo tu quando tutto funziona senza. I valori con `$` vengono presi alla lettera.
- **Limiti:** Il portachiavi protegge i valori sul disco ed evita che finiscano in Git. Un programma che avvii li vede, e anche altri programmi del tuo account possono interrogare un portachiavi sbloccato. Noctra salva i valori solo su questo computer, `noctra sync` non li copia.
- **Agente AI:** Non riceve le variabili, nemmeno tramite `noctra run`. Per avviare tu senza: `NOCTRA_ENV=0 noctra run`.
- **Dove:** GNOME Keyring o KWallet su Linux, il portachiavi su un Mac, cifrato da Windows in WSL. Su un server senza portachiavi usa `.env`.

## Database

`noctra db` mostra le tabelle e le righe dei database di un progetto. Legge soltanto.

| Comando | Scopo |
|---|---|
| `noctra db` / `noctra db shop.sqlite` | aprire la vista / con un certo database o file |
| `noctra db list` | tutti i database trovati |
| `noctra db tables` / `noctra db show orders` | le tabelle / le prime righe di una |
| `noctra db query "select …"` | una domanda in SQL, con `--json` o `--csv` per gli script, `--limit 50` per il numero di righe |
| `noctra db explain "select …"` | come il database trova le righe, senza porre la domanda |

Con più database, `--on NOME` ne sceglie uno.

- **Che cosa trova:** i file SQLite del progetto, indirizzi come `DATABASE_URL` e le variabili `DB_…` di Laravel dalla shell, dal portachiavi e da `.env`, e i container in esecuzione del progetto con PostgreSQL, MySQL o MariaDB.
- **Altri container:** Noctra non li apre da solo, soltanto per nome: `noctra db NOME`.
- **Password salvate dai programmi:** `noctra db` non usa `~/.mylogin.cnf`. Se una riga di `~/.pgpass` inizia con `*:`, quel file non vale per altri server indicati in un file del progetto. Le righe con un host fisso funzionano finché non c’è una riga simile.
- **Che cosa serve:** nulla per SQLite e per i database in Docker o Podman. Per un server altrove deve essere installato `psql` o `mariadb` (o `mysql`).
- **Tasti:** le frecce muovono, Invio mostra la riga intera, `s` ordina, `/` cerca in tutte le colonne, `d` mostra la struttura, `y` copia, `:` interroga in SQL, `?` mostra tutti i tasti, Esc torna indietro.
- **Seguire i riferimenti:** `↗` segna le colonne che puntano a un’altra tabella. `f` salta lì alla riga corrispondente. In ogni altra colonna mostra tutto ciò che è collegato alla riga, anche le tabelle che la richiamano, con il numero di righe. Esc torna indietro passo dopo passo.
- **Piano:** `x` mostra come il database trova le righe. Giallo significa che un passo scorre tutte le righe.
- **Su file:** `e` salva la vista con ricerca e ordine come CSV o JSON, secondo l’estensione del nome, fino a 100.000 righe. I file esistenti restano intatti.
- **Cronologia:** Ctrl+R mostra le domande precedenti in SQL. Invio chiede di nuovo, → modifica, `*` ne conserva una per sempre, `x` elimina. Sono salvate senza cifratura in `~/.local/state/noctra/db`, leggibili solo da te. Una domanda che inizia con uno spazio non viene salvata.
- **Sola lettura:** Noctra accetta una domanda di lettura alla volta, per i server senza `;` nemmeno dentro un testo, e dice al database di rifiutare le modifiche. Questo protegge dagli errori. Le funzioni del database con altri effetti vengono comunque eseguite, quindi per dati importanti usa un account che può solo leggere.
- **Limiti:** Una domanda termina dopo 15 secondi. La password passa dall’ambiente, mai da una riga di comando. Noctra non invia una password della shell o del portachiavi a un indirizzo che sta solo in `.env`. SQLite può mettere i suoi file ausiliari `-wal` e `-shm` accanto a un database.

## Server e container

`noctra ssh web1` si connette come `ssh web1`, ma con il prompt, i colori e le scorciatoie di Noctra. Le opzioni di ssh continuano a funzionare,
per esempio `noctra ssh -p 2222 io@web1`. Senza un nome scegli tra i server in `~/.ssh/config`.

- **Sul server:** Noctra non installa nulla e non ha bisogno di root. I suoi file sono in `~/.cache/noctra-lean`, i tuoi file sul server restano invariati.
- **Le impostazioni del server** vengono caricate per prime. Quelle per tmux e Vim restano, e così anche starship, Oh My Zsh e Powerlevel10k. Noctra sostituisce qualsiasi altro prompt, a meno che tu non imposti lì `NOCTRA_PROMPT=0`.
- **`local.zsh` non viene mai trasferito**, perché può contenere segreti.
- **tmux sul server:** anche lì Ctrl+A. Se sei già in tmux sul tuo computer, premi Ctrl+A due volte per quello interno.
- **Più server affiancati:** `noctra ssh --tiles web1 web2 web3` li apre in una finestra di tmux. Nell’elenco, Tab ne segna più di uno. Ctrl+A, poi `b` scrive in tutti insieme finché la cornice è rossa. Funziona in ogni finestra divisa. Ne fanno parte anche i riquadri aperti dopo, compresa la barra laterale dell’IA.
- **Un comando per tutti:** `noctra ssh --run "uptime" web1 web2` lo esegue nello stesso momento e mostra le risposte in ordine. Il codice è 1 se fallisce su un server. Qui ssh non chiede password, quindi serve una chiave.
- **Cosa è in esecuzione:** `noctra ssh --look web1`, o Ctrl+O nell’elenco, mostra carico, memoria e disco, le tue sessioni di tmux e screen e i container attivi. Invio apre ciò che scegli. Vedi i container se il tuo utente può usare lì Docker o Podman senza root.
- **Rimuovere:** `noctra ssh --clean web1`
- **Se non funziona**, per esempio con una shell con restrizioni, lì usa semplicemente `ssh`.

`noctra container` fa lo stesso per i container in esecuzione di Podman e Docker. Nei container senza bash e zsh, come Alpine, il prompt è più semplice.

Per i dev container, inserisci Noctra come dotfile in VS Code. Ogni nuovo dev container si avvia così con prompt, colori e scorciatoie:

```json
"dotfiles.repository": "alfavers/noctra"
```

## Test internet

`noctra speed` misura in circa 20 secondi download, upload e quanto rapida arriva una risposta.

- **Il voto** da A+ a F mostra quanto più tardano le risposte mentre la linea è piena. Un voto basso spiega perché le videochiamate si inceppano anche se la linea è veloce. Spesso aiuta SQM o QoS nel router.
- **Risultati precedenti:** `noctra speed history` li mostra, `noctra speed history clear` li elimina. Per gli script c’è `--json`.
- **Dall’altra parte** c’è il servizio pubblico di misura di Cloudflare. Vede il tuo indirizzo IP come ogni sito web. Noctra misura solo quando avvii il comando, e i risultati restano sul tuo computer.
- **Quantità di dati:** più veloce è la linea, più sono. 500 Mbit/s richiedono circa 250 MB per direzione, e non si superano mai 4 GB per direzione. Non usarlo quindi con un piccolo piano mobile.
- **Non troppo spesso:** Cloudflare limita quanto può chiedere un indirizzo. Dopo misure grandi può servire una pausa fino a un’ora; Noctra dice quanto.
- **Limiti:** non viene usato un proxy, e altri download nello stesso momento falsano il risultato.

## Scene e salvaschermo

`noctra scene` riempie la finestra con un piccolo mondo che risponde al mouse:

| Scena | Mouse | Clic |
|---|---|---|
| `pond` laghetto di koi | fa le onde | cibo, e le koi arrivano |
| `space` volo stellare | guida | salto |
| `fire` falò | è il vento | scintille |
| `fireworks` fuochi d’artificio | – | manda un razzo lì |
| `aurora` aurora boreale | le lucciole lo seguono | stella cadente |
| `code` pioggia di codice | allontana i caratteri | manda un anello |

- **Tasti:** ← e → cambiano scena, da 1 a 6 scelgono direttamente, Spazio fa clic in un punto a caso, `q` termina.
- **Salvaschermo:** `noctra scene saver 10` avvia una scena a caso dopo 10 minuti senza tasti, `noctra scene saver off` lo spegne. All’inizio è spento. Ogni tasto e ogni movimento del mouse lo termina. I programmi continuano dietro. Un tuo blocco in tmux o un tuo `TMOUT` in zsh resta, e allora lì non parte.
- **Nessun blocco:** non chiede password. Per bloccare usa il tuo sistema.
- **Dove parte:** sempre in tmux, altrimenti solo quando la shell attende un comando. Fuori da tmux una nuova impostazione vale nelle nuove finestre.
- **I colori** vengono dal tuo tema. Senza animazioni (`noctra motion off`) c’è un’immagine ferma. A batteria e via SSH ci sono meno immagini al secondo.

## Sfondo in movimento

`noctra backdrop` mette un’immagine in movimento dietro il testo, nei colori del tuo tema: `aurora` aurora boreale, `space` nubi di stelle, `pond` acqua, `snow` neve, `embers` braci.

- **Impostarlo:** `noctra backdrop` apre una scelta e la finestra la mostra subito. `noctra backdrop space soft` lo fa direttamente, le intensità sono `soft`, `normal` e `strong`. `noctra backdrop off` lo spegne. All’inizio è spento.
- **Dove funziona:** in kitty dalla 0.49 e in Ghostty, anche con tmux e Neovim. Ghostty rilegge l’impostazione con Ctrl+Maiusc+, e sul Mac con Cmd+Maiusc+,. Altri terminali come Ptyxis o GNOME Terminal non possono farlo, per loro c’è `noctra scene`.
- **Carico:** disegna la scheda grafica. In kitty l’immagine si muove solo mentre lavori nella finestra o un programma vi scrive qualcosa, poi resta ferma e non costa nulla. A batteria riduce l’autonomia, lì è meglio `off`.
- **Leggibilità:** la luminosità ha un limite fisso, testo, barre e selezione restano come sono. I commenti tenui si leggono meglio con `soft` e peggio con `strong`. Con `noctra motion off` è un’immagine ferma.

## Più computer

`noctra sync` mantiene uguali su tutti i computer tema, lingua, nome, linguaggi di programmazione, modello AI, `local.zsh` e le impostazioni di yazi e btop.

1. **Primo computer:** `noctra sync`. Se hai effettuato l’accesso a GitHub con `gh`, Noctra crea lì il repository privato `noctra-sync`. Altrimenti: `noctra sync setup` con l’indirizzo di un repository Git vuoto.
2. **Chiave:** `noctra sync key` la mostra. Conservala nel tuo gestore di password. Senza, nessuno può leggere i dati, nemmeno tu.
3. **Altro computer:** anche lì `noctra sync`, poi incolla la chiave.

Dopo basta `noctra sync` su ogni computer quando hai cambiato qualcosa.

- **Cifrato:** `age` cifra tutto sul tuo computer. Il repository contiene un solo file illeggibile.
- **Altri file:** `noctra sync add ~/.gitconfig` aggiunge file o cartelle della tua cartella home, `noctra sync remove` li toglie.
- **Non vengono mai incluse** le chiavi AI e la memoria dell’AI. Noctra esclude i file tipici con chiavi private e password, anche nelle cartelle che hai aggiunto. Non riconosce le password in altri file.
- **Modificato su due computer:** Noctra mostra la differenza e chiede. Tutto ciò che è stato sovrascritto lo trovi con `noctra restore`.
- **Eliminare:** se elimini un file sincronizzato o un tema, il prossimo `noctra sync` chiede se deve sparire anche dagli altri computer. Con no ritorna. Se nel frattempo un altro computer lo ha modificato, resta. Ciò che è stato eliminato lì si trova con `noctra restore`. Tutti i computer hanno bisogno di Noctra 1.28. Se qualcosa manca solo perché un disco non è collegato, interrompi con Ctrl+C. `noctra sync remove` toglie del tutto una voce dalla sincronizzazione, i file restano allora su ogni computer.
- **Interrompere:** `noctra sync off`

## Il tuo tema

`noctra theme new` apre un assistente. Scegli sfondo e accento, Noctra trova gli altri colori. Un’immagine mostra prompt, codice e diff mentre li cambi, e accanto a ogni colore c’è il suo contrasto.

- **Leggibile:** Il testo richiede un contrasto di 7:1 sullo sfondo, gli altri colori 4,5:1. ✗ indica ciò che si legge male, `f` lo ripara con il minor cambiamento possibile. **Contrasto: alto** chiede 7:1 (WCAG AAA) per tutti i colori, 4,5:1 su selezioni e parole evidenziate.
- **Tasti:** ←→ cambia, `+` `-` per la luminosità, `<` `>` per la forza, Invio accetta un colore come `#7fb0ff`, `z` sceglie a caso, `u` annulla, `s` salva.
- **Da un altro terminale:** `noctra theme import Dracula.conf` legge i temi di kitty, Ghostty e Windows Terminal (JSON).
- **Senza domande:** `noctra theme new mare --background '#0a1a20' --accent '#ff9966'`, anche con `--light`, `--soft`, `--strong` o `--contrast`.
- **Controllare:** `noctra theme check mare` elenca il contrasto di tutti i colori, `--fix` li ripara. Ci sono anche `noctra theme edit mare` e `noctra theme remove mare`.
- **Condividere:** Un tema è il file `~/.config/noctra/themes/mare.theme`. Contiene solo colori, niente al suo interno viene eseguito. `noctra sync` lo porta sugli altri computer. Se elimini un tema, la prossima sincronizzazione chiede se deve sparire anche lì.

## Chiaro, scuro e alto contrasto

`noctra theme auto` fa passare il tema da chiaro a scuro e viceversa con il sistema. Se il tuo tema attuale è scuro, resta quello per la modalità scura; se è chiaro, quello per la modalità chiara.
Per sceglierli entrambi in una volta: `noctra theme auto dawn velvet`. Un tema fisso come `noctra theme night` termina il cambio automatico.

- **Alto contrasto:** `contrast-dark` e `contrast-light`. Ogni colore del testo raggiunge almeno 7:1 (WCAG AAA) sullo sfondo e nelle righe modificate. Le parole evidenziate e le selezioni hanno almeno 4,5:1.
- **Contrasto attivato nel sistema:** con `auto`, Noctra usa allora da solo i temi ad alto contrasto.
- **Finestre aperte:** tmux, Neovim e kitty cambiano subito, le shell aperte al prossimo prompt.
- **Come funziona:** Linux e macOS segnalano il cambio tramite un piccolo servizio configurato da `auto`. In WSL e senza un servizio, Noctra controlla ogni volta che si apre una shell.

## Linguaggi di programmazione

`noctra stack` mostra e aggiunge ambienti. Per un’altra versione in un singolo progetto, esegui lì `mise use node@24`.
La versione viene registrata in `mise.toml` e si attiva quando entri nella cartella.

| Ambiente | Contiene |
|---|---|
| `node`, `deno` | JavaScript e TypeScript, con pnpm e Bun o con Deno |
| `python`, `ruby`, `php` | Python, Ruby, PHP con Composer |
| `go`, `rust`, `zig`, `cpp` | Go, Rust, Zig, CMake e Ninja per C e C++. Il compilatore C è quello del sistema |
| `java`, `kotlin`, `dotnet`, `swift` | Java, Kotlin con Gradle, .NET con C#, Swift |
| `flutter` | Flutter e Dart |
| `infra`, `cloud` | OpenTofu e Helm, kubectl, k9s e lazydocker |

Neovim configura da solo i language server e i colori della sintassi per questi linguaggi. Riconosce i framework in `package.json`: Vue, Nuxt, Svelte, Astro,
Angular, Tailwind CSS, Prisma, GraphQL e Biome. Il loro language server arriva con il primo progetto di cui ti fidi. React, Next.js, Django,
Laravel, Rails e Spring usano il language server del loro linguaggio. Spazio, poi `cf` formatta con il Prettier del progetto, altrimenti con Biome, Ruff o il language server.

## Animazioni

In ogni terminale: una luce sul logo in una nuova scheda e nel menu, movimento in Neovim e nell’indicatore dell’AI. Solo kitty ha la scia del cursore.
`noctra motion off` disattiva tutto, `noctra motion on` lo riattiva.
Se non scegli tu, vale l’impostazione del tuo sistema per la riduzione del movimento. Le finestre di Neovim aperte si adeguano subito.

## Gadget

`noctra dash` o Ctrl+A e poi `i` apre il pannello: orologio, meteo, processore, memoria, rete, scheda grafica, batteria, spazio su disco, concentrazione, attività, musica, i tuoi commit, calendario, programmi attivi, container, orologio mondiale e GitHub. Piccoli valori si trovano anche in alto in tmux e sotto il saluto.

Lì vive un gatto. Corre quando il processore ha molto da fare, balla con la musica, lavora con te mentre ti concentri, dorme di notte, si stanca con la batteria scarica e salta dopo un commit. Dietro vedi il tempo reale della tua città con pioggia, neve, nebbia o temporale, e senza città la stagione.

- **Attivare e disattivare:** `noctra gadgets` li mostra tutti, nel pannello premi `e`. Direttamente: `noctra gadgets off cat media`, `noctra gadgets bar off` per tmux, `noctra gadgets welcome off` per il saluto e `noctra gadgets off` per tutto.
- **Fine o economica:** `noctra gadgets quality high` disegna gatto e cielo con risoluzione doppia e più fluidità, `eco` con punti più grandi e meno calcolo. `auto` usa quella fine, e quella economica a batteria e via SSH. Nel pannello cambia il tasto `h`.
- **Meteo:** solo dopo `noctra gadgets city Roma`. Open-Meteo.com riceve allora il nome per la ricerca e poi solo la posizione, arrotondata a circa un chilometro. `noctra gadgets city off` la cancella, `noctra gadgets unit f` mostra i gradi Fahrenheit. Dati: Open-Meteo.com, CC BY 4.0.
- **Appuntamenti:** `noctra agenda add` chiede un file di calendario, una cartella con questi file o l’indirizzo privato di un calendario (iCal, `https://…`), come lo offrono Google, Outlook, iCloud e Nextcloud. Noctra lo legge ogni 15 minuti e non vi cambia mai nulla. L’indirizzo è come una password: resta in `~/.config/noctra/calendars.txt`, solo tu puoi leggere questo file e `noctra sync` lo esclude. tmux mostra solo l’ora del prossimo appuntamento, mai il titolo.
- **GitHub:** all’inizio è disattivato. `noctra gadgets on github` mostra le pull request aperte tramite il tuo accesso `gh`.
- **Stato:** `noctra status add example.com` controlla un sito web, `noctra status add proprietario/progetto` la CI di un progetto GitHub con il tuo `gh` connesso, anche se la CI gira altrove e comunica a GitHub solo il risultato. Noctra chiede ogni 5 minuti finché tmux con la sua barra o la dashboard è aperta. Se qualcosa si guasta, guarda una seconda volta prima di inviare una notifica, e avvisa di nuovo quando funziona. La scheda avverte anche 14 giorni prima che scada un certificato. `noctra status` termina con il codice 1 se qualcosa non funziona e con 3 se non è riuscito a saperlo, comodo negli script. Gli indirizzi restano in `~/.config/noctra/status.txt` su questo computer.
- **Orologio mondiale:** `noctra gadgets world America/New_York Asia/Tokyo`.
- Tutti gli altri valori restano sul tuo computer. Alcuni non esistono ovunque: la musica solo su Linux, la temperatura del processore non su macOS.
- I gadget richiedono `python3`. Con `noctra motion off` l’immagine resta ferma.

## Gadget tuoi

`noctra gadgets new caffe` crea un piccolo programma in `~/.config/noctra/gadgets`, `noctra gadgets test caffe` lo avvia e mostra la scheda e tutti gli errori. Il linguaggio è libero.

- Ciò che scrive diventa la scheda. La prima riga è anche il testo breve per tmux e il saluto. Un tabulatore porta il resto di una riga a destra.
- `:green Testo` colora una riga (red, orange, yellow, green, cyan, blue, purple, pink, muted), `:bar 70` disegna una barra in percentuale, `:graph 1 4 2 8` una curva.
- I commenti all’inizio del file decidono come appare: `noctra-title`, `noctra-icon`, `noctra-every` (`30s`, `5m`, `1h`), `noctra-bar: on` per tmux e `noctra-greeting: on` per il saluto.
- Un programma così gira con i tuoi permessi, quindi aggiungi solo ciò che conosci. Noctra avvia solo programmi che ti appartengono e che nessun altro può modificare, e li ferma dopo 20 secondi. `noctra sync` non li copia.
- Senza testo non c’è scheda. `noctra gadgets off caffe` lo disattiva, e una dashboard aperta trova un nuovo gadget dopo un riavvio.

## Notifiche

Se un comando è durato più di 20 secondi e la sua finestra non è in vista, una notifica dice che è finito o non è riuscito. `noctra notify 60` cambia il tempo, `noctra notify off` la disattiva, `noctra notify test` ne invia una di prova.

- Nomina solo il programma, per esempio `just test`, mai opzioni, nomi di file o ciò che segue.
- Editor, `ssh`, `less` e altri programmi in cui lavori restano in silenzio, come tutto ciò che termini con Ctrl+C. Per aggiungerne: `NOCTRA_QUIET=(name)` in `~/.config/noctra/local.zsh`.
- Via SSH la mostra il tuo terminale: kitty, Foot, iTerm2, Ghostty e WezTerm ne sono capaci.
- Se un terminale non rivela se la sua finestra è davanti, la notifica arriva sempre. Su un Mac Noctra guarda allora quale programma è davanti.

## Terminali

Noctra configura ciascuno di questi terminali che trova durante `noctra install`. Ne hai installato uno dopo? `noctra install --config-only`.

| Terminale | Dopo l’installazione |
|---|---|
| kitty | niente da fare |
| iTerm2 | l’installazione propone **Noctra** come predefinito, in seguito lo fa `noctra doctor --fix`. Poi riavvia iTerm2. I tuoi profili restano come sono |
| Ghostty | le schede aperte seguono il tema al prossimo prompt, tranne dentro tmux o con colori propri. Altrimenti ricarica la configurazione: Ctrl+Shift+, su Linux, Cmd+Shift+, su macOS |
| WezTerm, Alacritty | niente da fare, i cambi di tema hanno effetto subito |
| GNOME Terminal | l’installazione propone **Noctra** come predefinito, in seguito lo fa `noctra doctor --fix`. I cambi di tema hanno effetto subito |
| Ptyxis (Fedora), non come Flatpak | come GNOME Terminal, e Noctra cambia anche il font. In Ptyxis vale per tutti i profili |
| Foot, Terminator | niente da fare, le nuove finestre usano Noctra. Se avevi già configurato Terminator, fai clic destro e scegli **Noctra** in Profili |
| Konsole, Tilix, COSMIC Terminal | esegui `noctra doctor --fix` in quel terminale, poi apri una nuova scheda. Konsole mostra un nuovo tema solo dopo un riavvio |
| Xfce Terminal 1.1 o successivo | come Konsole. Non ha profili, quindi Noctra modifica le impostazioni stesse e le ripristina quando disinstalli |
| Terminale di macOS | come iTerm2, ma senza riavvio, se esegui l’installazione in questo terminale. Da macOS 26 in poi, le versioni precedenti non mostrano tutti i colori. Terminale conserva i colori di un profilo caricato. Se modifichi un tuo tema, Noctra propone di ricaricarlo. A mano: prima elimina il profilo nelle impostazioni, poi apri il file, altrimenti nasce un secondo profilo con un 1 nel nome. Le finestre aperte passano al profilo predefinito |
| Windows Terminal | riavvialo e apri **Noctra (Ubuntu)** nell’elenco dei profili, vedi sotto |

Se hai già una tua configurazione per WezTerm, o una tua sezione `[general]` in Alacritty, l’installazione mostra la riga che devi
aggiungere. Converti prima un vecchio `alacritty.yml` con `alacritty migrate`. In questi terminali Ctrl+Shift+I apre l’AI come pannello laterale, nelle finestre strette sotto le 110 colonne nell’intera finestra.
Foot supporta entrambe le scorciatoie; negli altri terminali Linux e in Windows Terminal usa Alt+I, nel Terminale di macOS `noctra ai side`. Fuori da tmux, Noctra apre per questo una sessione tmux, che termina con la shell.
Su un Mac sono stati testati iTerm2, Ghostty, WezTerm, kitty e il Terminale con macOS 27 e Apple Silicon.

### Windows Terminal con WSL 2

Noctra gira dentro WSL. Se non lo hai ancora, apri PowerShell come amministratore, esegui `wsl --install -d Ubuntu` e riavvia Windows.
Poi in PowerShell, senza diritti di amministratore:

```powershell
irm https://raw.githubusercontent.com/alfavers/noctra/main/install.ps1 -OutFile install.ps1
powershell -ExecutionPolicy Bypass -File .\install.ps1
```

La prima riga scarica soltanto lo script, così puoi leggerlo prima. `Bypass` vale solo per questa singola chiamata. Se sei già dentro WSL, lì basta la normale installazione.

- **Font:** se manca dopo il riavvio di Windows Terminal, disconnettiti da Windows e accedi di nuovo.
- **Pannello laterale AI:** Alt+I, in tmux anche Ctrl+A, poi a.
- **Appunti:** `y` in Neovim copia in Windows, Ctrl+Shift+V incolla da Windows.
- **Chiavi API:** Windows le cifra per il tuo utente Windows. Sono salvate in `~/.config/noctra/keys`.
- **Modalità automatica:** in WSL i comandi chiedono ancora conferma, lì la sandbox non è ancora abilitata.

Questa procedura non è ancora stata testata su un vero computer Windows.

## AI

`noctra ai setup` configura il provider, `noctra ai` avvia la conversazione, `noctra ai "domanda"` esegue una singola richiesta.
Le risposte appaiono paragrafo per paragrafo mentre vengono scritte. Ctrl+C interrompe l’agente. `noctra ai forget` elimina le chiavi salvate.

**Ollama:** `noctra ai setup ollama` usa un modello sul tuo computer, senza chiave e senza costi. Il tuo codice e le tue domande restano
lì. Installa Ollama da ollama.com e carica un modello che sappia usare strumenti, per esempio `ollama pull qwen3:8b`. La configurazione
offre solo modelli adatti e nessuno che Ollama esegua nel suo cloud. I modelli piccoli fanno più errori di quelli grandi dei
fornitori, quindi controlla bene le loro modifiche. Senza scheda grafica una risposta può richiedere minuti. Noctra usa un contesto di
32.768 token, `OLLAMA_CONTEXT_LENGTH=65536` permette conversazioni più lunghe e richiede più memoria. L’agente richiede un modello con almeno 8.192.
`OLLAMA_HOST` indica un altro indirizzo. Se è un altro computer, ha bisogno di https, e il tuo codice va lì.

**Pannello laterale:** Ctrl+Shift+I o Alt+I lo apre e lo chiude, in tmux anche Ctrl+A e poi a. `noctra ai side`
fa lo stesso. L’agente continua a lavorare mentre il pannello è chiuso, solo `/exit` lo termina. Ogni progetto ha la propria conversazione.

| Nella conversazione | Effetto |
|---|---|
| `/auto` | attiva e disattiva la modalità automatica |
| `/until comando` | lavorare finché questo comando riesce; `/until off` termina |
| `/undo` | annulla le modifiche ai file dell’ultima richiesta |
| `/compact` | riassumi la conversazione; puoi aggiungere ciò che conta |
| `/sessions` | mostra tutte le conversazioni di questo progetto con numero, data e modello |
| `/resume [n.]` | riprendi l’ultima conversazione o quella scelta, provider e modello devono essere gli stessi |
| `/rename [n.] nome` | rinomina questa conversazione o quella scelta |
| `/delete n.` | elimina definitivamente una conversazione, dopo una conferma |
| `/memory` | mostra le note |
| `/remember testo` | memorizza per questo progetto, con `user:` davanti per tutti i progetti |
| `/forget 2` | rimuovi la nota 2 |
| `/new`, `/help`, `/exit` | nuova conversazione, aiuto, esci |

**Modalità automatica:** l’agente salva le modifiche senza chiedere. I comandi girano in una sandbox senza rete su una vista copiata del
progetto, poi vengono applicati i file modificati. `/undo` annulla anche questi. Ti viene comunque chiesta conferma

- per i file che avviano programmi da soli, per esempio `mise.toml`, hook di Git o dotfile,
- per più di 2000 file modificati o 100 MB in una volta,
- se un comando fallisce nella sandbox o ha bisogno di altro, per esempio `npm install` o `git commit`. In quel caso non ne viene
  applicato nulla, e decidi tu se può essere eseguito normalmente.

La sandbox richiede Linux e Bubblewrap 0.11 o successivo. Senza, anche su macOS, ogni comando chiede conferma. Il codice scritto dall’agente
viene eseguito con i tuoi permessi non appena tu o uno dei tuoi programmi lo avvia, per esempio un editor o un servizio che
sorveglia i file. Guarda prima le modifiche con `gd`.

**Memoria:** l’agente propone cosa vorrebbe memorizzare e lo salva solo con il tuo consenso. Le note sono
file leggibili in `~/.config/noctra/memory`. Password e chiavi non vanno messe lì.

**Le conversazioni lunghe** vengono riassunte automaticamente. Dopo ogni risposta vedi quanto è pieno il contesto. Tutte le conversazioni
sono salvate in chiaro in `~/.local/state/noctra/ai`.

### Lavorare finché funziona davvero

`noctra ai until "just test"` fa lavorare l’IA a giri: modificare, verificare, migliorare. Puoi aggiungere un compito: `noctra ai until "just test" "Aggiungi una ricerca"`. In una conversazione `/until just test` fa lo stesso e vale poi per ogni richiesta.

- **Noctra verifica da sé:** il comando lo avvia Noctra, non l’IA. Solo il suo risultato chiude il lavoro, non ciò che dice l’IA.
- **Limiti:** finisce dopo 8 giri, o appena l’IA non modifica più nulla. `/undo` annulla in una volta le modifiche di tutti i giri.
- **Consenso:** le modifiche chiedono come sempre, con `a` le permetti tutte. La verifica gira nella sandbox, perché l’IA può aver scritto ciò che vi parte. Se non riesce, o non c’è una sandbox, Noctra chiede una volta se questo comando può girare normalmente.
- **Test modificati:** se l’IA ha modificato anche dei test, alla fine c’è scritto. Guardali, perché un test riesce anche se lo si indebolisce.
- **Costi:** ogni giro è una nuova richiesta al tuo fornitore.

Anche senza `/until`, ogni richiesta con modifiche termina con l’ultimo comando riuscito dopo, o con la nota che le modifiche non sono verificate. I file che un comando permesso normalmente modifica o elimina da sé non sono contati.

## Personalizzare

| Cosa | Dove |
|---|---|
| Alias, variabili, funzioni personali | `~/.config/noctra/local.zsh` |
| Altre cartelle di progetti | `projects=/home/io/Projects:/srv/code` in `~/.config/noctra/settings.conf` |
| kitty, tmux, Git | nel rispettivo file, sotto il blocco Noctra |
| yazi | `~/.config/noctra/yazi/yazi.toml`; i plugin di `ya pkg` restano |
| Disattivare la schermata di benvenuto | `export NOCTRA_WELCOME=0` in `~/.zshenv` |

Le tue configurazioni per Neovim, yazi, btop e Lazygit hanno la precedenza su quelle di Noctra.

## Se qualcosa si blocca

| Problema | Soluzione |
|---|---|
| Errore poco chiaro | `noctra doctor` indica la causa e il comando |
| I simboli appaiono come riquadri | scegli il font *JetBrainsMono Nerd Font* nel terminale; in kitty è già impostato |
| Recuperare un vecchio file | `noctra restore` |
| La shell si avvia lentamente | `noctra bench`, poi controlla `local.zsh` |
