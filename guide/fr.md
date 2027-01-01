## start · Premiers pas

1. `noctra` ouvre le menu, `noctra help` affiche toutes les commandes.
2. `p` choisit un projet et l’ouvre dans tmux avec les fenêtres *code*, *shell* et *git*.
3. **Ctrl+A**, puis **d** quitte le projet. Tout continue de tourner, `p` vous y ramène.
4. **Ctrl+Maj+I** ou Alt+I ouvre et ferme l’IA sur le côté.

Un raccourci oublié ? `noctra keys`. Un problème ? `noctra doctor`.

## shell · Taper plus vite

- **Tab** complète avec recherche et aperçu, **→** accepte la suggestion grise.
- **Ctrl+R** cherche dans l’historique, **Ctrl+T** insère un fichier.
- `z nom` saute vers un dossier fréquent, `y` ouvre le gestionnaire de fichiers.
- `nr` lance, teste et compile votre projet, `noctra new` en crée un nouveau.
- `noctra env set NOM` met un secret du projet dans le trousseau, `nr` le transmet au programme. Les fichiers `.env` fonctionnent toujours.
- `noctra db` montre les bases de données du projet, en lecture seule : SQLite, ainsi que PostgreSQL et MySQL dans des conteneurs. `f` suit les références vers d’autres tables.
- `ll`, `la` et `lt` listent les fichiers, `b fichier` les affiche en couleur, `md fichier` met en forme le Markdown.
- **Alt+A** transforme « trouver les gros fichiers » en commande, sans l’exécuter.

## tmux · Projets et fenêtres

Chaque raccourci commence par **Ctrl+A**, puis :

- `|` et `-` divisent le panneau, `h` `j` `k` `l` en changent
- `c` ouvre une fenêtre, `1` à `9` en choisissent une
- `p` projet, `g` Lazygit, `t` shell, `a` IA
- `[` remonte, `v` sélectionne, `y` copie

Noctra trouve les projets dans `~/Projects` et les dossiers semblables.

`noctra ssh` apporte prompt et raccourcis sur les serveurs, `noctra container` dans les conteneurs.

Ctrl+A, puis `b` écrit dans toutes les parties d’une fenêtre à la fois, et le cadre devient rouge. `noctra ssh --tiles web1 web2` ouvre ainsi plusieurs serveurs côte à côte.

## git · Git

- `gs` état, `gd` modifications, `ga` indexer, `gc` commit
- `gcm` demande à l’IA un message de commit
- `gl` historique, `gsw` changer de branche, `gp` push, `gpl` pull
- `lg` ouvre Lazygit pour tout le reste

## editor · Neovim

`v fichier` ouvre l’éditeur. La **barre d’espace** affiche toutes les commandes après un instant. Les principales :

- Espace Espace : chercher un fichier, Espace `f` `g` : chercher du texte
- Espace `e` : arborescence, Espace `/` : commenter la ligne
- `gd` : aller à la définition, `K` : documentation, Espace `c` `r` : renommer
- Espace `t` `t` : test à cet endroit, F9 : point d’arrêt, F5 : déboguer
- **Ctrl+\\** : terminal ouvert ou fermé
- Espace `?` : chercher dans toutes les touches
- Espace `w` : enregistrer, Espace `q` : fermer

Vos propres réglages vont dans `~/.config/noctra/nvim.lua`.

## ai · Agent IA

`noctra ai setup` configure Claude, OpenAI, Mistral ou un modèle sur votre ordinateur (Ollama). Ensuite, `ai` démarre la conversation dans le projet.

- Écrivez simplement ce qu’il vous faut : « Trouve pourquoi le test échoue. »
- Chaque modification et chaque commande demande votre accord. `/auto` laisse l’agent travailler seul, `/undo` annule ses modifications.
- `/remember texte` garde une note, `/memory` les affiche toutes.
- `/compact` résume une longue conversation, `/resume` reprend la dernière.
- Chaque conversation est enregistrée : `/sessions` les affiche, `/resume 2` ouvre, `/rename 2 nom` renomme, `/delete 2` supprime.

Les fichiers lus sont envoyés au fournisseur choisi. Les fichiers contenant des secrets sont bloqués.

## look · Apparence et langue

- `noctra theme` change le thème avec un aperçu, `noctra lang` la langue.
- `noctra theme auto` passe du clair au sombre avec le système, `noctra theme contrast-dark` a un contraste particulièrement élevé.
- `noctra theme new` crée votre propre thème et vérifie le contraste.
- `noctra motion off` désactive toutes les animations, `noctra motion on` les réactive.
- `noctra dash` ouvre le tableau de bord avec météo, ordinateur et chat. `noctra gadgets` active ou désactive chaque partie, `noctra gadgets city Paris` choisit la ville.
- `noctra focus 25` lance une session de concentration, `noctra todo Texte` note une tâche.
- `noctra agenda add` ajoute votre calendrier, `noctra agenda` l’affiche. `noctra notify 30` prévient quand une longue commande est terminée.
- `noctra status add example.com` surveille un site ou, avec `propriétaire/projet`, une CI. `noctra gadgets new cafe` crée votre propre gadget.
- `noctra stack` installe des langages de programmation.
- Vos réglages Zsh vont dans `~/.config/noctra/local.zsh`.
- `noctra sync` apporte vos réglages, chiffrés, sur d’autres ordinateurs.

## trouble · En cas de problème

- `noctra doctor` vérifie tout et indique la solution, `noctra doctor --fix` corrige aussitôt.
- Des carrés à la place des symboles ? Choisissez la police *JetBrainsMono Nerd Font* dans votre terminal.
- `noctra install` répare l’installation sans toucher à vos réglages.
- `noctra restore` restaure une sauvegarde, `noctra uninstall` supprime Noctra.
