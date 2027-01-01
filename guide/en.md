## start · First steps

1. `noctra` opens the menu, `noctra help` lists all commands.
2. `p` picks a project and opens it in tmux with the windows *code*, *shell* and *git*.
3. **Ctrl+A**, then **d** leaves the project. Everything keeps running, `p` takes you back.
4. **Ctrl+Shift+I** or Alt+I opens and closes the AI at the side.

Forgot a shortcut? `noctra keys`. Something is stuck? `noctra doctor`.

## shell · Type faster

- **Tab** completes with search and preview, **→** accepts the grey suggestion.
- **Ctrl+R** searches the history, **Ctrl+T** inserts a file.
- `z name` jumps to a folder you visit often, `y` opens the file manager.
- `nr` starts, tests and builds your project, `noctra new` creates a new one.
- `noctra env set NAME` puts a secret of the project into the keyring, `nr` hands it to the program. `.env` files keep working.
- `noctra db` shows the databases of the project, read only: SQLite, and PostgreSQL and MySQL in containers. `f` follows references to other tables.
- `ll`, `la` and `lt` list files, `b file` shows them in colour, `md file` renders Markdown.
- **Alt+A** turns "find large files" into a command without running it.

## tmux · Projects and windows

Every shortcut starts with **Ctrl+A**, then:

- `|` and `-` split the pane, `h` `j` `k` `l` move between panes
- `c` opens a window, `1` to `9` select one
- `p` project, `g` Lazygit, `t` shell, `a` AI
- `[` scrolls back, `v` selects, `y` copies

Noctra finds projects in `~/Projects` and similar folders.

`noctra ssh` brings your prompt and shortcuts to servers, `noctra container` to containers.

Ctrl+A, then `b` types into all parts of a window at once, and the frame turns red. `noctra ssh --tiles web1 web2` opens several servers side by side like that.

## git · Git

- `gs` status, `gd` changes, `ga` stage, `gc` commit
- `gcm` lets the AI suggest a commit message
- `gl` history, `gsw` switch branch, `gp` push, `gpl` pull
- `lg` opens Lazygit for everything else

## editor · Neovim

`v file` opens the editor. The **space bar** shows all commands after a short wait. The most important ones:

- Space Space: find a file, Space `f` `g`: find text
- Space `e`: file tree, Space `/`: comment the line
- `gd`: go to definition, `K`: documentation, Space `c` `r`: rename
- Space `t` `t`: test at this place, F9: breakpoint, F5: start debugging
- **Ctrl+\\**: terminal on and off
- Space `?`: search all keys
- Space `w`: save, Space `q`: close

Your own settings belong in `~/.config/noctra/nvim.lua`.

## ai · AI agent

`noctra ai setup` sets up Claude, OpenAI, Mistral or a model on your own computer (Ollama). After that, `ai` starts the conversation in the project.

- Just write what you need: "Find out why the test fails."
- Every change and every command asks first. `/auto` lets the agent work on its own, `/undo` takes changes back.
- `/remember text` keeps a note, `/memory` shows all of them.
- `/compact` summarizes a long conversation, `/resume` continues the last one.
- Every conversation is saved: `/sessions` shows them, `/resume 2` opens, `/rename 2 name` renames, `/delete 2` deletes.

Files the agent reads go to the provider you chose. Files with secrets are blocked.

## look · Appearance and language

- `noctra theme` changes the theme with a preview, `noctra lang` the language.
- `noctra theme auto` switches between light and dark with the system, `noctra theme contrast-dark` has especially high contrast.
- `noctra theme new` designs your own theme and checks the contrast.
- `noctra motion off` switches all animations off, `noctra motion on` on again.
- `noctra dash` opens the dashboard with weather, computer and cat. `noctra gadgets` switches each part on or off, `noctra gadgets city Hamburg` picks the city.
- `noctra focus 25` times a focus session, `noctra todo Text` keeps a task.
- `noctra agenda add` brings your calendar in, `noctra agenda` shows it. `noctra notify 30` tells you when a long command is done.
- `noctra status add example.com` watches a website or, with `owner/project`, a CI. `noctra gadgets new coffee` creates a gadget of your own.
- `noctra stack` sets up programming languages.
- Your own Zsh settings belong in `~/.config/noctra/local.zsh`.
- `noctra sync` brings your settings to other computers, encrypted.

## trouble · When something does not work

- `noctra doctor` checks everything and names the solution, `noctra doctor --fix` repairs it at once.
- Boxes instead of symbols? Choose the font *JetBrainsMono Nerd Font* in your terminal.
- `noctra install` repairs the setup and leaves your settings alone.
- `noctra restore` brings back a backup, `noctra uninstall` removes Noctra.
