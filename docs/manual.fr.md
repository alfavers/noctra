# Manuel – Noctra

[Deutsch](manual.de.md) · [English](manual.en.md) · Français · [Español](manual.es.md) · [Italiano](manual.it.md) · [Português](manual.pt.md) · [Türkçe](manual.tr.md)

## Le premier jour

1. Ouvrez kitty. L’écran d’accueil montre les principaux raccourcis.
2. Tapez `noctra` et parcourez le menu. Il contient aussi un court **guide**.
3. Tapez `p` et choisissez un projet. Les plus récents sont en haut, ● signifie : déjà ouvert. tmux s’ouvre avec les fenêtres *code*, *shell* et *git*.
4. Quittez le projet avec **Ctrl+A**, puis **d**. Tout continue de tourner, `p` vous y ramène.

## Shell

| Saisie | Effet |
|---|---|
| Tab | complétion avec recherche et aperçu |
| → | accepter la suggestion grise |
| ↑ | dernière commande qui commence comme votre saisie |
| Ctrl+R | chercher dans tout l’historique |
| Ctrl+T / Alt+C | insérer un fichier / changer de dossier |
| Ctrl+X, Ctrl+E | modifier la commande dans l’éditeur |
| Alt+A | transformer une description en commande (IA) |
| `z nom` | sauter vers un dossier fréquent |
| `y` | gestionnaire de fichiers ; le shell suit à la fermeture |
| `ll`, `la`, `lt` | liste, avec les fichiers cachés, en arborescence |
| `b fichier` / `md fichier` | afficher un fichier en couleur / du Markdown mis en forme |
| `v fichier` / `btop` | éditeur / moniteur système |
| `mkcd dossier` / `..` / `...` | créer un dossier et y entrer / remonter d’un niveau / de deux |

Raccourcis Git : `g` Git, `gs` état, `ga` indexer, `gd` diff, `gds` diff indexé, `gc` commit, `gcm` commit avec proposition de l’IA,
`gl` historique, `gp` push, `gpl` pull, `gsw` changer de branche, `lg` Lazygit. `git dft` affiche un diff selon la syntaxe.

`noctra` suivi de Tab affiche toutes les commandes. Tab complète aussi les thèmes, langues, stacks et sauvegardes.

## kitty

| Touches | Effet |
|---|---|
| Ctrl+Maj+T | nouvel onglet dans le même dossier |
| Ctrl+Maj+Entrée | diviser la fenêtre |
| Ctrl+Maj+Moins / Ctrl+Maj+\ | diviser l’un sous l’autre / côte à côte |
| Ctrl+Maj+I ou Alt+I | ouvrir et fermer le panneau de l’IA |
| Alt+flèches | changer de fenêtre |
| Ctrl+Maj+Z | agrandir la fenêtre et revenir |
| Ctrl+Plus / Ctrl+Moins | taille de la police, Ctrl+0 la rétablit |

## tmux

Chaque raccourci commence par **Ctrl+A**.

| Ensuite | Effet |
|---|---|
| `c` / `1`–`9` | nouvelle fenêtre / choisir une fenêtre |
| <code>&#124;</code> / `-` | diviser côte à côte / l’un sous l’autre |
| `h` `j` `k` `l` | changer de panneau, en majuscule : changer la taille |
| `p` / `g` | projet / Lazygit en superposition |
| `t` | terminal flottant, affiché ou masqué, il reste (`noctra float`) |
| `N` | notes du projet |
| `b` | écrire dans tous les volets à la fois |
| `a` | ouvrir et fermer le panneau de l’IA |
| `i` | tableau de bord avec chat et météo |
| `[`, puis `v` et `y` | remonter, sélectionner, copier |
| `r` | recharger la configuration |

## Espaces de travail, terminal flottant et notes

**Après un redémarrage de l’ordinateur**, tmux est vide. Noctra note chaque minute où vous étiez :

- **Restaurer :** `noctra project` le propose en première entrée pendant la première demi-heure. `noctra workspace restore` marche à tout moment, `noctra workspace` montre les derniers états et `noctra workspace restore 2` en prend un plus ancien.
- **Ce qui revient :** sessions, fenêtres, disposition et dossiers. Neovim, Vim, Helix, Lazygit, Lazydocker, Yazi, btop, htop et k9s redémarrent, le reste reçoit un shell.
- **Ce qui n’est pas enregistré :** les saisies, les sorties et les arguments des programmes. Les fichiers restent sur cet ordinateur.
- **Désactiver :** `noctra workspace off`. `noctra workspace forget` supprime ce qui est mémorisé.

**Terminal flottant :** Ctrl+A, puis `t` l’ouvre au-dessus de votre fenêtre, les mêmes touches le masquent. Ce qui y tourne continue. Chaque session a le sien. `exit` le termine.

**Notes :** Ctrl+A, puis `N` ouvre les notes du projet dans votre éditeur. `noctra note renouveler le certificat` ajoute une ligne, `noctra note show` montre tout. Hors des projets, il y a un fichier commun. Elles sont dans `~/.local/share/noctra/notes`, pas dans le dépôt.

## Neovim

La barre d’espace ouvre après un instant un aperçu de toutes les commandes.

| Touches | Effet |
|---|---|
| Espace, Espace | chercher un fichier |
| Espace, `f` `g` | chercher du texte dans le projet |
| Espace, `f` `b` / `f` `r` | fichiers ouverts / récents |
| Espace, `f` `s` / `f` `d` | symboles du fichier / erreurs et avertissements |
| Espace, `e` | arborescence |
| `gd` / `K` | aller à la définition / documentation |
| Espace, `c` `a` / `c` `r` / `c` `f` | action / renommer / mettre en forme |
| Espace, `c` `d` / `g` `l` | message à cet endroit / commits |
| Espace, `g` `g` / `g` `d` / `g` `h` | Lazygit / afficher les modifications / historique de l’endroit |
| Espace, `t` `t` / `t` `f` / `t` `a` | test à cet endroit / tous ceux du fichier / tous ceux du projet |
| Espace, `t` `l` / `t` `o` / `t` `s` | répéter le dernier test / sortie / aperçu |
| F9 ou Espace, `d` `b` | poser et retirer un point d’arrêt, avec condition `d` `B` |
| F5 ou Espace, `d` `c` | lancer le programme dans le débogueur, puis continuer |
| Espace, `t` `d` | lancer le test à cet endroit dans le débogueur |
| Espace, `d` `n` / `d` `i` / `d` `o` | ligne suivante / entrer dans la fonction / en sortir |
| Espace, `d` `v` / `d` `u` / `d` `x` | valeur sous le curseur / vue ouverte ou fermée / arrêter |
| Espace, `/` / `x` / `?` | commenter la ligne / fermer le tampon / chercher dans toutes les touches |
| Espace, `w` / `q` | enregistrer / fermer |
| Ctrl+H / J / K / L | changer de fenêtre |
| Ctrl+\ | terminal ouvert ou fermé ; deux fois Échap pour remonter et copier |

Vos propres réglages vont dans `~/.config/noctra/nvim.lua`, par exemple `vim.g.format_on_save = true`.

Les serveurs de langage s’installent en arrière-plan au premier démarrage. `:Mason` montre l’avancement.
Ceux de TypeScript, Python, Rust, Go, Java et Dart peuvent exécuter du code du projet. L’éditeur demande donc à la première
ouverture si vous faites confiance au projet. `:NoctraTrust` change la réponse en oui, `:NoctraTrust!` en non.

### Tests et débogage

Cela fonctionne pour JavaScript et TypeScript (Vitest, Jest), Python (pytest, unittest), Go et Rust. ✓ et ✗ s’affichent à côté du test, le message sur la
ligne de l’erreur. À l’arrêt, la vue montre les variables, les appels, les points d’arrêt et la sortie. Noctra télécharge le débogueur la première fois.
Les tests et les programmes ne s’exécutent que dans les projets auxquels vous faites confiance.
F10 et F11 fonctionnent aussi : ligne suivante et entrer dans la fonction. Dans GNOME Terminal et Ptyxis, F11 passe en plein écran.

## Commandes

| Commande | Rôle |
|---|---|
| `noctra` | ouvrir le menu |
| `noctra help` / `noctra help sujet` | afficher toutes les commandes / le guide d’un sujet, par exemple `ai` ou `git` |
| `noctra guide` | guide avec choix du sujet |
| `noctra project`, `p` | choisir un projet et l’ouvrir dans tmux |
| `noctra workspace` / `noctra workspace restore` | afficher / restaurer les espaces de travail |
| `noctra note` / `noctra note …` | ouvrir les notes du projet / ajouter une ligne |
| `noctra run`, `nr` | afficher et lancer les tâches du projet : `nr test`, `nr build`, `nr start` |
| `noctra env` / `noctra env set NOM` | variables du projet / mettre un secret dans le trousseau |
| `noctra db` / `noctra db query SQL` | consulter les bases de données du projet / interroger en SQL |
| `noctra new` / `noctra new next shop` | nouveau projet à partir d’un modèle |
| `noctra ssh` / `noctra ssh web1` | choisir un serveur / se connecter avec Noctra |
| `noctra ssh --tiles web1 web2` / `--run "uptime" web1 web2` / `--look web1` | plusieurs serveurs côte à côte / une commande pour tous / montrer ce qui y tourne |
| `noctra speed` | mesurer la vitesse d’internet |
| `noctra scene` / `noctra scene saver 10` | des scènes vivantes, aussi comme économiseur d’écran |
| `noctra backdrop` / `noctra backdrop off` | arrière-plan animé derrière le texte |
| `noctra container` | choisir un conteneur actif et y entrer avec Noctra |
| `noctra sync` / `noctra sync add .gitconfig` | garder les mêmes réglages sur d’autres ordinateurs / ajouter un fichier |
| `noctra ai`, `ai` | agent IA, voir plus bas |
| `noctra ai until "just test"` | l’IA travaille jusqu’à ce que la commande réussisse |
| `noctra commit`, `gcm` | proposer un message de commit pour les modifications indexées |
| `noctra theme` | changer de thème avec aperçu en direct, ou directement : `noctra theme dawn` |
| `noctra theme auto` | clair et sombre avec le système |
| `noctra theme new` | créer votre propre thème, Noctra vérifie le contraste |
| `noctra motion on` / `noctra motion off` | activer ou désactiver les animations |
| `noctra dash` / `noctra cat` | tableau de bord en direct avec tous les gadgets / seulement le chat, dans toute la fenêtre |
| `noctra gadgets` / `noctra gadgets city Paris` | activer ou désactiver les gadgets / ville pour la météo |
| `noctra focus 25` / `noctra focus stop` | minuteur avec une notification à la fin |
| `noctra todo Text` / `noctra todo done 1` | noter une tâche / la terminer |
| `noctra agenda` / `noctra agenda add` | les rendez-vous des deux prochaines semaines / ajouter un calendrier |
| `noctra status` / `noctra status add propriétaire/projet` | état de vos sites et de votre CI / surveiller un site ou un projet GitHub |
| `noctra gadgets new cafe` / `noctra gadgets test cafe` | créer votre propre gadget / l’essayer |
| `noctra notify 30` / `noctra notify off` | notification pour les commandes de plus de 30 secondes / la désactiver |
| `noctra lang` | changer de langue |
| `noctra stack` / `noctra stack rust` | afficher et ajouter des langages de programmation |
| `noctra keys` | raccourcis |
| `noctra doctor` / `noctra doctor --fix` | vérifier l’installation / corriger les problèmes trouvés |
| `noctra bench` | mesurer le temps de démarrage du shell |
| `noctra install` | compléter ou réparer l’installation, options avec `--help` |
| `noctra update` | récupérer et installer la nouvelle version |
| `noctra restore` | lister et restaurer les sauvegardes |
| `noctra uninstall` | retirer Noctra de votre configuration |

## Lancer et créer des projets

`noctra run`, en bref `nr`, montre tout ce que le projet sait faire et lance votre choix. Avec un nom, c’est direct : selon le projet,
`nr test` lance par exemple `pnpm run test`, `cargo test` ou `php artisan test`. Ajoutez simplement les autres arguments : `nr test --watch`.
Noctra reconnaît le gestionnaire de paquets au fichier de verrouillage. Les tâches de `package.json`, `composer.json`, `justfile` et `Makefile` sont incluses.
La liste ne fait que lire des fichiers ; le code du projet ne s’exécute que lorsque vous choisissez une tâche.

`noctra new` crée un projet avec le modèle officiel du framework, avec Git et la version du langage dans `mise.toml`. Si le langage
manque, Noctra propose de l’installer. Le projet arrive dans votre premier dossier de projets, en général `~/Projects`. Les modèles viennent d’Internet.
Lancez un nouveau projet Next.js avec `nr dev`, car `nr start` y attend d’abord `nr build`.

## Secrets et .env

Un projet a souvent besoin de mots de passe et de clés. Avec Noctra, ils peuvent rester dans le trousseau du système au lieu d’un fichier lisible, et `noctra run` les transmet au programme au démarrage. Un fichier `.env` fonctionne toujours, seul ou avec le trousseau.

| Commande | Rôle |
|---|---|
| `noctra env` | noms de toutes les variables et leur origine, jamais les valeurs |
| `noctra env set NOM` | demande la valeur et l’enregistre, les plus longues ainsi : `noctra env set KEY <key.pem` |
| `noctra env show NOM` / `noctra env remove NOM` | afficher une valeur / la supprimer |
| `noctra env import` / `noctra env export` | reprendre `.env` dans le trousseau / écrire `.env` depuis le trousseau |
| `noctra env file on` / `noctra env file off` | `noctra run` charge aussi `.env` / ne le charge plus |
| `noctra env run commande` | lancer n’importe quelle commande avec les variables |
| `noctra env copy dossier` | reprendre d’un autre projet, par exemple après le déplacement du dossier |
| `noctra env list` / `noctra env clear` | tous les projets avec des variables / supprimer celles de ce projet |

- **Garder .env comme avant :** Vous n’avez rien à faire. La plupart des frameworks lisent eux-mêmes le fichier. Pour les autres programmes, il y a `noctra env file on`, aussi avec un autre nom : `noctra env file .env.local`.
- **Ce qui l’emporte :** d’abord ce qui est déjà défini dans le shell, puis le trousseau, puis le fichier.
- **Ce qui compte comme projet :** le dossier avec `.git`, sans Git le dossier dans lequel vous avez enregistré les variables, avec tout ce qu’il contient. Si un autre projet se trouve plus tard au même endroit, Noctra demande d’abord.
- **Reprise :** Votre fichier reste tel quel. Supprimez-le vous-même quand tout fonctionne sans lui. Les valeurs avec `$` sont reprises telles quelles.
- **Limites :** Le trousseau protège les valeurs sur le disque et évite qu’elles finissent dans Git. Un programme que vous lancez les voit, et d’autres programmes sous votre compte peuvent aussi interroger un trousseau déverrouillé. Noctra garde les valeurs sur cet ordinateur seulement, `noctra sync` ne les copie pas.
- **Agent IA :** Il ne reçoit pas les variables, même par `noctra run`. Pour démarrer vous-même sans elles : `NOCTRA_ENV=0 noctra run`.
- **Où :** GNOME Keyring ou KWallet sous Linux, le trousseau sur Mac, chiffré par Windows sous WSL. Sur un serveur sans trousseau, utilisez `.env`.

## Bases de données

`noctra db` montre les tables et les lignes des bases de données d’un projet. La commande ne fait que lire.

| Commande | Rôle |
|---|---|
| `noctra db` / `noctra db shop.sqlite` | ouvrir la vue / avec une base ou un fichier précis |
| `noctra db list` | toutes les bases trouvées |
| `noctra db tables` / `noctra db show orders` | les tables / les premières lignes d’une table |
| `noctra db query "select …"` | une question en SQL, avec `--json` ou `--csv` pour les scripts, `--limit 50` pour le nombre de lignes |
| `noctra db explain "select …"` | comment la base trouve les lignes, sans poser la question |

S’il y a plusieurs bases, `--on NOM` en choisit une.

- **Ce qui est trouvé :** les fichiers SQLite du projet, les adresses comme `DATABASE_URL` et les variables `DB_…` de Laravel venant du shell, du trousseau et de `.env`, ainsi que les conteneurs en cours du projet avec PostgreSQL, MySQL ou MariaDB.
- **Autres conteneurs :** Noctra ne les ouvre pas de lui-même, seulement par leur nom : `noctra db NOM`.
- **Mots de passe enregistrés par les programmes :** `noctra db` n’utilise pas `~/.mylogin.cnf`. Si une ligne de `~/.pgpass` commence par `*:`, ce fichier ne vaut pas pour les autres serveurs nommés par un fichier du projet. Les lignes avec un hôte fixe fonctionnent tant qu’il n’y a pas de telle ligne.
- **Ce qu’il faut :** rien pour SQLite ni pour les bases dans Docker ou Podman. Pour un serveur ailleurs, `psql` ou `mariadb` (ou `mysql`) doit être installé.
- **Touches :** les flèches déplacent, Entrée montre la ligne entière, `s` trie, `/` cherche dans toutes les colonnes, `d` montre la structure, `y` copie, `:` interroge en SQL, `?` montre toutes les touches, Échap revient.
- **Suivre les références :** `↗` marque les colonnes qui renvoient à une autre table. `f` y saute à la ligne correspondante. Dans toute autre colonne, il montre tout ce qui est lié à la ligne, y compris les tables qui y renvoient, avec le nombre de lignes. Échap revient pas à pas.
- **Plan :** `x` montre comment la base trouve les lignes. Le jaune signifie qu’une étape parcourt toutes les lignes.
- **Vers un fichier :** `e` enregistre la vue avec sa recherche et son ordre en CSV ou JSON, selon l’extension du nom, jusqu’à 100 000 lignes. Les fichiers existants restent intacts.
- **Historique :** Ctrl+R montre les questions précédentes en SQL. Entrée repose la question, → la modifie, `*` en garde une durablement, `x` supprime. Elles sont stockées sans chiffrement dans `~/.local/state/noctra/db`, lisibles par vous seul. Une question qui commence par une espace n’est pas enregistrée.
- **Lecture seule :** Noctra accepte une seule question de lecture à la fois, pour les serveurs sans `;` même dans un texte, et demande à la base de refuser les modifications. Cela protège des erreurs. Les fonctions de la base qui ont d’autres effets s’exécutent quand même : pour des données importantes, prenez un compte qui peut seulement lire.
- **Limites :** Une question s’arrête après 15 secondes. Le mot de passe passe par l’environnement, jamais par une ligne de commande. Noctra n’envoie pas un mot de passe du shell ou du trousseau à une adresse qui ne figure que dans `.env`. SQLite peut placer ses fichiers auxiliaires `-wal` et `-shm` à côté d’une base.

## Serveurs et conteneurs

`noctra ssh web1` se connecte comme `ssh web1`, mais avec le prompt, les couleurs et les raccourcis de Noctra. Les options de ssh fonctionnent toujours,
par exemple `noctra ssh -p 2222 moi@web1`. Sans nom, vous choisissez parmi les serveurs de `~/.ssh/config`.

- **Sur le serveur :** Noctra n’installe rien et n’a pas besoin de root. Ses fichiers sont dans `~/.cache/noctra-lean`, les vôtres restent inchangés.
- **Les réglages du serveur** sont chargés d’abord. Les siens pour tmux et Vim restent, tout comme starship, Oh My Zsh et Powerlevel10k. Noctra remplace tout autre prompt, sauf si vous y définissez `NOCTRA_PROMPT=0`.
- **`local.zsh` n’est jamais transféré**, car il peut contenir des secrets.
- **tmux sur le serveur :** Ctrl+A là aussi. Si vous êtes déjà dans tmux chez vous, appuyez deux fois sur Ctrl+A pour celui de l’intérieur.
- **Plusieurs côte à côte :** `noctra ssh --tiles web1 web2 web3` les ouvre dans une fenêtre de tmux. Dans la liste, Tab en marque plusieurs. Ctrl+A, puis `b` écrit dans tous à la fois tant que le cadre est rouge. Cela marche dans toute fenêtre divisée. Les panneaux ouverts ensuite en font partie, aussi la barre latérale de l’IA.
- **Une commande pour tous :** `noctra ssh --run "uptime" web1 web2` l’exécute en même temps et montre les réponses dans l’ordre. Le code est 1 si elle échoue sur un serveur. ssh ne demande ici aucun mot de passe, il vous faut donc une clé.
- **Ce qui y tourne :** `noctra ssh --look web1`, ou Ctrl+O dans la liste, montre charge, mémoire et disque, vos sessions de tmux et screen et les conteneurs actifs. Entrée ouvre votre choix. Vous voyez les conteneurs si votre utilisateur peut y employer Docker ou Podman sans root.
- **Retirer :** `noctra ssh --clean web1`
- **Si cela ne marche pas**, par exemple avec un shell restreint, utilisez simplement `ssh`.

`noctra container` fait de même pour les conteneurs actifs de Podman et Docker. Dans les conteneurs sans bash ni zsh, comme Alpine, le prompt est plus simple.

Pour les dev containers, indiquez Noctra comme dotfiles dans VS Code. Chaque nouveau dev container démarre alors avec prompt, couleurs et raccourcis :

```json
"dotfiles.repository": "alfavers/noctra"
```

## Test internet

`noctra speed` mesure en environ 20 secondes la réception, l’envoi et la rapidité d’une réponse.

- **La note** de A+ à F montre combien les réponses tardent en plus quand la ligne est pleine. Une mauvaise note explique pourquoi les appels vidéo saccadent alors que la ligne est rapide. SQM ou QoS dans le routeur aide souvent.
- **Résultats précédents :** `noctra speed history` les montre, `noctra speed history clear` les supprime. Pour les scripts, il y a `--json`.
- **En face** se trouve le service public de mesure de Cloudflare. Il voit votre adresse IP comme tout site web. Noctra ne mesure que si vous lancez la commande, et les résultats restent sur votre ordinateur.
- **Quantité de données :** plus la ligne est rapide, plus il y en a. 500 Mbit/s demandent environ 250 Mo par sens, et jamais plus de 4 Go par sens. Évitez-le donc avec un petit forfait mobile.
- **Pas trop souvent :** Cloudflare limite ce qu’une adresse peut demander. Après de grandes mesures, une pause allant jusqu’à une heure peut être nécessaire ; Noctra l’indique alors.
- **Limites :** aucun proxy n’est utilisé, et d’autres téléchargements simultanés faussent le résultat.

## Scènes et économiseur d’écran

`noctra scene` remplit la fenêtre d’un petit monde qui répond à la souris :

| Scène | Souris | Clic |
|---|---|---|
| `pond` bassin de koïs | fait des vagues | nourriture, les koïs viennent |
| `space` vol stellaire | dirige | saut |
| `fire` feu de camp | est le vent | étincelles |
| `fireworks` feu d’artifice | – | envoie une fusée à cet endroit |
| `aurora` aurore boréale | les lucioles la suivent | étoile filante |
| `code` pluie de code | écarte les caractères | envoie un anneau |

- **Touches :** ← et → changent de scène, 1 à 6 choisissent directement, Espace clique à un endroit au hasard, `q` quitte.
- **Économiseur d’écran :** `noctra scene saver 10` lance une scène au hasard après 10 minutes sans touche, `noctra scene saver off` le désactive. Au départ, il est désactivé. Toute touche et tout mouvement de souris y met fin. Les programmes continuent derrière. Un verrouillage à vous dans tmux ou votre propre `TMOUT` dans zsh reste, et il n’y démarre alors pas.
- **Aucun verrou :** il ne demande pas de mot de passe. Pour verrouiller, utilisez votre système.
- **Où il démarre :** toujours dans tmux, sinon seulement quand le shell attend une commande. Hors de tmux, un nouveau réglage vaut dans les nouvelles fenêtres.
- **Les couleurs** viennent de votre thème. Sans animations (`noctra motion off`), une image reste immobile. Sur batterie et par SSH, il y a moins d’images par seconde.

## Arrière-plan animé

`noctra backdrop` place une image animée derrière le texte, aux couleurs de votre thème : `aurora` aurore boréale, `space` nuages d’étoiles, `pond` eau, `snow` neige, `embers` braises.

- **Réglage :** `noctra backdrop` ouvre une sélection et la fenêtre la montre aussitôt. `noctra backdrop space soft` le fait directement, les intensités sont `soft`, `normal` et `strong`. `noctra backdrop off` le désactive. Au départ il est désactivé.
- **Où cela marche :** dans kitty à partir de 0.49 et dans Ghostty, aussi avec tmux et Neovim. Ghostty relit le réglage avec Ctrl+Maj+, et sur Mac avec Cmd+Maj+,. D’autres terminaux comme Ptyxis ou GNOME Terminal ne le peuvent pas, `noctra scene` est là pour eux.
- **Charge :** c’est la carte graphique qui dessine. Dans kitty, l’image ne bouge que pendant que vous travaillez dans la fenêtre ou qu’un programme y affiche quelque chose, puis elle s’arrête et ne coûte rien. Sur batterie, l’autonomie diminue, mieux vaut alors `off`.
- **Lisibilité :** la luminosité a une limite fixe, le texte, les barres et la sélection ne changent pas. Les commentaires pâles se lisent le mieux avec `soft` et le moins bien avec `strong`. Avec `noctra motion off`, c’est une image fixe.

## Plusieurs ordinateurs

`noctra sync` garde identiques sur tous les ordinateurs le thème, la langue, le nom, les langages de programmation, le modèle d’IA, `local.zsh` et les réglages de yazi et btop.

1. **Premier ordinateur :** `noctra sync`. Si vous êtes connecté à GitHub avec `gh`, Noctra y crée le dépôt privé `noctra-sync`. Sinon : `noctra sync setup` avec l’adresse d’un dépôt Git vide.
2. **Clé :** `noctra sync key` l’affiche. Gardez-la dans votre gestionnaire de mots de passe. Sans elle, personne ne peut lire les données, pas même vous.
3. **Autre ordinateur :** là aussi `noctra sync`, puis collez la clé.

Ensuite, `noctra sync` suffit sur chaque ordinateur quand vous avez changé quelque chose.

- **Chiffré :** `age` chiffre tout sur votre ordinateur. Le dépôt ne contient qu’un fichier illisible.
- **Autres fichiers :** `noctra sync add ~/.gitconfig` ajoute des fichiers ou dossiers de votre dossier personnel, `noctra sync remove` les retire.
- **Jamais inclus :** les clés d’IA et la mémoire de l’IA. Noctra écarte les fichiers typiques contenant clés privées et mots de passe, même dans les dossiers ajoutés. Il ne reconnaît pas les mots de passe dans d’autres fichiers.
- **Modifié sur deux ordinateurs :** Noctra montre la différence et demande. Tout ce qui a été écrasé se retrouve avec `noctra restore`.
- **Supprimer :** si vous supprimez un fichier synchronisé ou un thème, le prochain `noctra sync` demande s’il doit aussi disparaître des autres ordinateurs. Avec non, il revient. Si un autre ordinateur l’a modifié entre-temps, il reste. Ce qui y a été supprimé se retrouve avec `noctra restore`. Tous les ordinateurs ont besoin de Noctra 1.28. Si quelque chose manque seulement parce qu’un disque n’est pas branché, arrêtez avec Ctrl+C. `noctra sync remove` retire entièrement une entrée de la synchronisation, les fichiers restent alors sur chaque ordinateur.
- **Arrêter :** `noctra sync off`

## Votre propre thème

`noctra theme new` ouvre un assistant. Vous choisissez le fond et l’accent, Noctra trouve les autres couleurs. Une image montre l’invite, du code et un diff pendant les changements, et le contraste figure à côté de chaque couleur.

- **Lisible :** Le texte demande un contraste de 7:1 sur le fond, les autres couleurs 4,5:1. ✗ indique ce qui est peu lisible, `f` le répare avec le plus petit changement possible. **Contraste : élevé** demande 7:1 (WCAG AAA) pour toutes les couleurs, 4,5:1 sur les sélections et les mots mis en évidence.
- **Touches :** ←→ change, `+` `-` pour la luminosité, `<` `>` pour l’intensité, Entrée prend une couleur comme `#7fb0ff`, `z` tire au hasard, `u` revient en arrière, `s` enregistre.
- **Depuis un autre terminal :** `noctra theme import Dracula.conf` lit les thèmes de kitty, Ghostty et Windows Terminal (JSON).
- **Sans questions :** `noctra theme new mer --background '#0a1a20' --accent '#ff9966'`, aussi avec `--light`, `--soft`, `--strong` ou `--contrast`.
- **Vérifier :** `noctra theme check mer` affiche le contraste de toutes les couleurs, `--fix` les répare. Il y a aussi `noctra theme edit mer` et `noctra theme remove mer`.
- **Partager :** Un thème est le fichier `~/.config/noctra/themes/mer.theme`. Il ne contient que des couleurs, rien n’y est exécuté. `noctra sync` l’emporte sur vos autres ordinateurs. Si vous supprimez un thème, la prochaine synchronisation demande s’il doit aussi y disparaître.

## Clair, sombre et contraste élevé

`noctra theme auto` fait passer le thème du clair au sombre avec le système. Si votre thème actuel est sombre, il reste celui du mode sombre ; s’il est clair, celui du mode clair.
Pour choisir les deux à la fois : `noctra theme auto dawn velvet`. Un thème fixe comme `noctra theme night` met fin au changement automatique.

- **Contraste élevé :** `contrast-dark` et `contrast-light`. Chaque couleur de texte atteint au moins 7:1 (WCAG AAA) sur le fond et dans les lignes modifiées. Les mots surlignés et les sélections ont au moins 4,5:1.
- **Contraste activé dans le système :** avec `auto`, Noctra prend alors de lui-même les thèmes de contraste.
- **Fenêtres ouvertes :** tmux, Neovim et kitty changent aussitôt, les shells ouverts à la prochaine invite.
- **Fonctionnement :** Linux et macOS signalent le changement par un petit service que `auto` met en place. Sous WSL et sans service, Noctra vérifie à l’ouverture d’un shell.

## Langages de programmation

`noctra stack` affiche et ajoute des environnements. Pour une autre version dans un projet, lancez-y `mise use node@24`.
La version est inscrite dans `mise.toml` et s’active dès que vous entrez dans le dossier.

| Environnement | Contenu |
|---|---|
| `node`, `deno` | JavaScript et TypeScript, avec pnpm et Bun ou avec Deno |
| `python`, `ruby`, `php` | Python, Ruby, PHP avec Composer |
| `go`, `rust`, `zig`, `cpp` | Go, Rust, Zig, CMake et Ninja pour C et C++. Le compilateur C vient du système |
| `java`, `kotlin`, `dotnet`, `swift` | Java, Kotlin avec Gradle, .NET avec C#, Swift |
| `flutter` | Flutter et Dart |
| `infra`, `cloud` | OpenTofu et Helm, kubectl, k9s et lazydocker |

Neovim installe lui-même les serveurs de langage et la coloration. Il reconnaît les frameworks dans `package.json` : Vue, Nuxt, Svelte, Astro,
Angular, Tailwind CSS, Prisma, GraphQL et Biome. Leur serveur arrive avec le premier projet auquel vous faites confiance. React, Next.js, Django,
Laravel, Rails et Spring utilisent le serveur de leur langage. Espace puis `cf` formate avec le Prettier du projet, sinon avec Biome, Ruff ou le serveur de langage.

## Animations

Dans tous les terminaux : une lumière sur le logo à l’ouverture et dans le menu, le mouvement dans Neovim et l’affichage de l’IA. Seul kitty a la traînée du curseur.
`noctra motion off` désactive tout, `noctra motion on` le réactive.
Sans choix de votre part, le réglage de votre système pour réduire les animations s’applique. Les fenêtres Neovim ouvertes suivent aussitôt.

## Gadgets

`noctra dash` ou Ctrl+A puis `i` ouvre le tableau de bord : horloge, météo, processeur, mémoire, réseau, carte graphique, batterie, stockage, concentration, tâches, musique, vos commits, calendrier, programmes actifs, conteneurs, horloge mondiale et GitHub. De petites valeurs figurent aussi en haut de tmux et sous l’accueil.

Un chat y habite. Il court quand le processeur a beaucoup à faire, danse sur la musique, travaille avec vous pendant la concentration, dort la nuit, se fatigue quand la batterie est vide et saute après un commit. Derrière lui, la vraie météo de votre ville avec pluie, neige, brouillard ou orage, et sans ville la saison.

- **Activer et désactiver :** `noctra gadgets` les montre tous, dans le tableau de bord appuyez sur `e`. Directement : `noctra gadgets off cat media`, `noctra gadgets bar off` pour tmux, `noctra gadgets welcome off` pour l’accueil et `noctra gadgets off` pour tout.
- **Fine ou économe :** `noctra gadgets quality high` dessine le chat et le ciel avec une résolution doublée et plus de fluidité, `eco` avec des points plus gros et moins de calcul. `auto` choisit fine, et économe sur batterie et par SSH. Dans le tableau de bord, la touche `h` change.
- **Météo :** seulement après `noctra gadgets city Paris`. Open-Meteo.com reçoit alors le nom pour la recherche, puis seulement la position arrondie à un kilomètre environ. `noctra gadgets city off` la supprime, `noctra gadgets unit f` affiche les degrés Fahrenheit. Données : Open-Meteo.com, CC BY 4.0.
- **Rendez-vous :** `noctra agenda add` demande un fichier de calendrier, un dossier de tels fichiers ou l’adresse privée d’un calendrier (iCal, `https://…`), comme en proposent Google, Outlook, iCloud et Nextcloud. Noctra le lit toutes les 15 minutes et n’y change jamais rien. L’adresse est comme un mot de passe : elle reste dans `~/.config/noctra/calendars.txt`, vous seul pouvez lire ce fichier, et `noctra sync` le laisse de côté. tmux montre seulement l’heure du prochain rendez-vous, jamais son titre.
- **GitHub :** désactivé au départ. `noctra gadgets on github` montre les pull requests ouvertes avec votre connexion `gh`.
- **État :** `noctra status add example.com` surveille un site web, `noctra status add propriétaire/projet` la CI d’un projet GitHub avec votre `gh` connecté, même si la CI tourne ailleurs et ne fait que prévenir GitHub. Noctra demande toutes les 5 minutes tant que tmux avec sa barre ou le tableau de bord est ouvert. Si quelque chose tombe en panne, il regarde une deuxième fois avant d’envoyer une notification, et prévient à nouveau quand cela remarche. La carte avertit aussi 14 jours avant la fin d’un certificat. `noctra status` se termine avec le code 1 si quelque chose est en panne et avec 3 s’il n’a pas pu le savoir, pratique dans les scripts. Les adresses restent dans `~/.config/noctra/status.txt` sur cet ordinateur.
- **Horloge mondiale :** `noctra gadgets world America/New_York Asia/Tokyo`.
- Toutes les autres valeurs restent sur votre ordinateur. Certaines n’existent pas partout : la musique seulement sous Linux, la température du processeur pas sous macOS.
- Les gadgets ont besoin de `python3`. Avec `noctra motion off`, l’image reste immobile.

## Vos propres gadgets

`noctra gadgets new cafe` crée un petit programme dans `~/.config/noctra/gadgets`, `noctra gadgets test cafe` le lance et montre la carte et toutes les erreurs. Le langage est libre.

- Ce qu’il affiche devient la carte. La première ligne est aussi le texte court pour tmux et l’accueil. Une tabulation place le reste d’une ligne à droite.
- `:green Texte` colore une ligne (red, orange, yellow, green, cyan, blue, purple, pink, muted), `:bar 70` dessine une barre en pour cent, `:graph 1 4 2 8` une courbe.
- Des commentaires en haut du fichier décident de l’affichage : `noctra-title`, `noctra-icon`, `noctra-every` (`30s`, `5m`, `1h`), `noctra-bar: on` pour tmux et `noctra-greeting: on` pour l’accueil.
- Un tel programme tourne avec vos droits, n’ajoutez donc que ce que vous connaissez. Noctra ne lance que des programmes qui vous appartiennent et que personne d’autre ne peut modifier, et les arrête après 20 secondes. `noctra sync` ne les copie pas.
- Sans texte, pas de carte. `noctra gadgets off cafe` le désactive, et un tableau de bord ouvert trouve un nouveau gadget après un redémarrage.

## Notifications

Quand une commande a duré plus de 20 secondes et que sa fenêtre n’est pas en vue, une notification vous dit qu’elle est terminée ou a échoué. `noctra notify 60` change la durée, `noctra notify off` la désactive, `noctra notify test` en envoie une pour essayer.

- Seul le programme est nommé, par exemple `just test`, jamais les options, les noms de fichiers ni la suite.
- Les éditeurs, `ssh`, `less` et les autres programmes dans lesquels vous travaillez restent muets, comme tout ce que vous arrêtez avec Ctrl+C. Pour en ajouter : `NOCTRA_QUIET=(name)` dans `~/.config/noctra/local.zsh`.
- Par SSH, c’est votre propre terminal qui l’affiche : kitty, Foot, iTerm2, Ghostty et WezTerm savent le faire.
- Si un terminal ne dit pas si sa fenêtre est devant, la notification arrive toujours. Sur un Mac, Noctra regarde alors quel programme est devant.

## Terminaux

Noctra configure chacun de ces terminaux s’il le trouve pendant `noctra install`. Installé plus tard ? `noctra install --config-only`.

| Terminal | Après l’installation |
|---|---|
| kitty | rien à faire |
| iTerm2 | l’installation propose **Noctra** par défaut, plus tard `noctra doctor --fix` le fait. Redémarrez ensuite iTerm2. Vos profils restent inchangés |
| Ghostty | les onglets ouverts suivent le thème à la prochaine invite, sauf dans tmux ou avec vos propres couleurs. Sinon, recharger la configuration : Ctrl+Maj+, sous Linux, Cmd+Maj+, sous macOS |
| WezTerm, Alacritty | rien à faire, les changements de thème agissent aussitôt |
| GNOME Terminal | l’installation propose de choisir **Noctra** par défaut, plus tard `noctra doctor --fix` le fait. Les changements de thème agissent aussitôt |
| Ptyxis (Fedora), pas en Flatpak | comme GNOME Terminal, et Noctra change aussi la police. Dans Ptyxis, elle vaut pour tous les profils |
| Foot, Terminator | rien à faire, les nouvelles fenêtres utilisent Noctra. Si Terminator était déjà configuré, faites un clic droit et choisissez **Noctra** sous Profils |
| Konsole, Tilix, COSMIC Terminal | exécutez `noctra doctor --fix` dans ce terminal, puis ouvrez un nouvel onglet. Konsole n’affiche un nouveau thème qu’après un redémarrage |
| Xfce Terminal à partir de 1.1 | comme Konsole. Il n’a pas de profils, Noctra change donc les réglages eux-mêmes et les rétablit à la désinstallation |
| Terminal de macOS | comme iTerm2, mais sans redémarrage, si vous lancez l’installation dans ce terminal. À partir de macOS 26, les versions plus anciennes n’affichent pas toutes les couleurs. Terminal garde les couleurs d’un profil chargé. Si vous modifiez votre propre thème, Noctra propose de le recharger. À la main : supprimez d’abord le profil dans les réglages, puis ouvrez le fichier, sinon un second profil avec un 1 au nom apparaît. Les fenêtres ouvertes passent alors au profil par défaut |
| Windows Terminal | le redémarrer et ouvrir **Noctra (Ubuntu)** dans la liste des profils, voir plus bas |

Si vous avez déjà votre propre configuration WezTerm, ou une section `[general]` dans Alacritty, l’installation affiche la ligne à
ajouter. Convertissez d’abord un ancien `alacritty.yml` avec `alacritty migrate`. Dans ces terminaux, Ctrl+Maj+I ouvre l’IA en panneau latéral, et dans les fenêtres de moins de 110 colonnes, dans toute la fenêtre.
Foot connaît les deux ; dans les autres terminaux de Linux et dans Windows Terminal, utilisez Alt+I, dans le Terminal de macOS `noctra ai side`. Hors de tmux, Noctra ouvre pour cela une session tmux qui se termine avec le shell.
Sur un Mac, iTerm2, Ghostty, WezTerm, kitty et le Terminal ont été testés sous macOS 27 avec Apple Silicon.

### Windows Terminal avec WSL 2

Noctra fonctionne dans WSL. S’il manque, ouvrez PowerShell en tant qu’administrateur, lancez `wsl --install -d Ubuntu` et redémarrez Windows.
Ensuite dans PowerShell, sans droits d’administrateur :

```powershell
irm https://raw.githubusercontent.com/alfavers/noctra/main/install.ps1 -OutFile install.ps1
powershell -ExecutionPolicy Bypass -File .\install.ps1
```

La première ligne ne fait que télécharger le script, vous pouvez le lire avant. `Bypass` ne vaut que pour cet appel. Si vous êtes déjà dans WSL, l’installation normale y suffit.

- **Police :** si elle manque après le redémarrage de Windows Terminal, déconnectez-vous de Windows puis reconnectez-vous.
- **Panneau de l’IA :** Alt+I, dans tmux aussi Ctrl+A, puis a.
- **Presse-papiers :** `y` dans Neovim copie vers Windows, Ctrl+Maj+V colle depuis Windows.
- **Clés d’API :** Windows les chiffre pour votre utilisateur Windows. Elles se trouvent dans `~/.config/noctra/keys`.
- **Mode automatique :** dans WSL, les commandes demandent toujours votre accord, le bac à sable n’y est pas encore validé.

Cette voie n’a pas encore été testée sur un vrai ordinateur Windows.

## IA

`noctra ai setup` configure le fournisseur, `noctra ai` démarre la conversation, `noctra ai "question"` confie une seule tâche.
Les réponses s’affichent paragraphe par paragraphe. Ctrl+C arrête l’agent. `noctra ai forget` supprime les clés enregistrées.

**Ollama :** `noctra ai setup ollama` utilise un modèle sur votre propre ordinateur, sans clé et sans frais. Votre code et vos questions y
restent. Installez Ollama depuis ollama.com et chargez un modèle qui sait utiliser des outils, par exemple `ollama pull qwen3:8b`. La configuration
ne propose que des modèles adaptés et aucun qu’Ollama exécute dans son cloud. Les petits modèles font plus d’erreurs que les grands
des fournisseurs, vérifiez donc bien leurs modifications. Sans carte graphique, une réponse peut prendre des minutes. Noctra utilise un
contexte de 32 768 tokens, `OLLAMA_CONTEXT_LENGTH=65536` permet des conversations plus longues et demande plus de mémoire. L’agent demande un modèle d’au moins 8 192.
`OLLAMA_HOST` indique une autre adresse. Si c’est un autre ordinateur, il lui faut https, et votre code y est envoyé.

**Panneau latéral :** Ctrl+Maj+I ou Alt+I l’ouvre et le ferme, dans tmux aussi Ctrl+A puis a. `noctra ai side`
fait la même chose. L’agent continue de travailler quand il est fermé, seul `/exit` y met fin. Chaque projet a sa propre conversation.

| Dans la conversation | Effet |
|---|---|
| `/auto` | activer ou désactiver le mode automatique |
| `/until commande` | travailler jusqu’à ce que cette commande réussisse ; `/until off` y met fin |
| `/undo` | annuler les modifications de fichiers de la dernière tâche |
| `/compact` | résumer la conversation ; ajoutez au besoin ce qui compte |
| `/sessions` | afficher toutes les conversations du projet avec numéro, date et modèle |
| `/resume [n°]` | reprendre la dernière conversation ou celle choisie, avec le même fournisseur et le même modèle |
| `/rename [n°] nom` | renommer cette conversation ou celle choisie |
| `/delete n°` | supprimer définitivement une conversation, après confirmation |
| `/memory` | afficher les notes |
| `/remember texte` | retenir pour ce projet, avec `user:` devant pour tous les projets |
| `/forget 2` | supprimer la note 2 |
| `/new`, `/help`, `/exit` | nouvelle conversation, aide, quitter |

**Mode automatique :** l’agent enregistre les modifications sans demander. Les commandes tournent dans un bac à sable sans réseau, sur
une vue copiée du projet, puis les fichiers modifiés sont repris. `/undo` les annule aussi. Votre accord reste nécessaire

- pour les fichiers qui lancent des programmes d’eux-mêmes, par exemple `mise.toml`, les hooks Git ou les dotfiles,
- pour plus de 2000 fichiers modifiés ou 100 Mo à la fois,
- si une commande échoue dans le bac à sable ou a besoin de plus, par exemple `npm install` ou `git commit`. Rien n’en est alors
  repris, et vous décidez si elle peut s’exécuter normalement.

Le bac à sable exige Linux et Bubblewrap 0.11 ou plus récent. Sans lui, y compris sous macOS, chaque commande demande votre accord. Le code écrit par
l’agent s’exécute avec vos droits dès que vous ou l’un de vos programmes le lance, par exemple un éditeur ou un service qui
surveille les fichiers. Examinez d’abord les modifications avec `gd`.

**Mémoire :** l’agent propose ce qu’il aimerait retenir et ne l’enregistre qu’avec votre accord. Les notes sont des
fichiers lisibles dans `~/.config/noctra/memory`. Les mots de passe et les clés n’y ont pas leur place.

**Les longues conversations** sont résumées automatiquement. Après chaque réponse, vous voyez le remplissage du contexte. Toutes les conversations
sont enregistrées sans chiffrement dans `~/.local/state/noctra/ai`.

### Travailler jusqu’à ce que cela marche vraiment

`noctra ai until "just test"` fait travailler l’IA par tours : modifier, vérifier, améliorer. Vous pouvez ajouter une tâche : `noctra ai until "just test" "Ajoute une recherche"`. Dans une conversation, `/until just test` fait de même et vaut ensuite pour chaque demande.

- **Noctra vérifie lui-même :** c’est Noctra qui lance la commande, pas l’IA. Seul son résultat met fin au travail, pas ce que dit l’IA.
- **Limites :** fin après 8 tours, ou dès que l’IA ne modifie plus rien. `/undo` annule d’un coup les modifications de tous les tours.
- **Accord :** les modifications demandent comme toujours, `a` les autorise toutes. La vérification tourne dans le bac à sable, car l’IA a pu écrire ce qui y démarre. Si elle ne réussit pas, ou sans bac à sable, Noctra demande une fois si cette commande peut tourner normalement.
- **Tests modifiés :** si l’IA a aussi modifié des tests, c’est indiqué à la fin. Regardez-les, car un test réussit aussi quand on l’affaiblit.
- **Coût :** chaque tour est une nouvelle requête à votre fournisseur.

Même sans `/until`, chaque demande avec des modifications se termine par la dernière commande réussie ensuite, ou par la mention que les modifications ne sont pas vérifiées. Les fichiers qu’une commande autorisée normalement modifie ou supprime elle-même ne sont pas comptés.

## Personnaliser

| Quoi | Où |
|---|---|
| Alias, variables, vos propres fonctions | `~/.config/noctra/local.zsh` |
| Autres dossiers de projets | `projects=/home/moi/Projects:/srv/code` dans `~/.config/noctra/settings.conf` |
| kitty, tmux, Git | dans le fichier concerné, sous le bloc de Noctra |
| yazi | `~/.config/noctra/yazi/yazi.toml` ; les extensions de `ya pkg` sont conservées |
| Désactiver l’écran d’accueil | `export NOCTRA_WELCOME=0` dans `~/.zshenv` |

Vos propres configurations de Neovim, yazi, btop et Lazygit ont priorité sur celles de Noctra.

## En cas de problème

| Problème | Solution |
|---|---|
| Erreur peu claire | `noctra doctor` indique la cause et la commande |
| Des carrés à la place des symboles | choisir la police *JetBrainsMono Nerd Font* dans le terminal ; dans kitty, elle est déjà réglée |
| Récupérer un ancien fichier | `noctra restore` |
| Le shell démarre lentement | `noctra bench`, puis vérifier `local.zsh` |
