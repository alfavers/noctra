# Manual – Noctra

[Deutsch](manual.de.md) · English · [Français](manual.fr.md) · [Español](manual.es.md) · [Italiano](manual.it.md) · [Português](manual.pt.md) · [Türkçe](manual.tr.md)

## Your first day

1. Open kitty. The welcome screen shows the most important shortcuts.
2. Type `noctra` and look at the menu. It also has a short **guide**.
3. Type `p` and pick a project. Recent ones are at the top, ● means: already running. tmux opens with the windows *code*, *shell* and *git*.
4. Leave the project with **Ctrl+A**, then **d**. Everything keeps running, `p` takes you back.

## Shell

| Input | Effect |
|---|---|
| Tab | completion with search and preview |
| → | accept the grey suggestion |
| ↑ | last command that starts like what you typed |
| Ctrl+R | search the whole history |
| Ctrl+T / Alt+C | insert a file / change to a folder |
| Ctrl+X, Ctrl+E | edit the command in the editor |
| Alt+A | turn a description into a command (AI) |
| `z name` | jump to a folder you visit often |
| `y` | file manager; the shell follows when you quit |
| `ll`, `la`, `lt` | list, with hidden files, as a tree |
| `b file` / `md file` | show a file in colour / rendered Markdown |
| `v file` / `btop` | editor / system monitor |
| `mkcd folder` / `..` / `...` | create a folder and enter it / one level up / two |

Git shortcuts: `g` Git, `gs` status, `ga` stage, `gd` diff, `gds` staged diff, `gc` commit, `gcm` commit with an AI suggestion,
`gl` history, `gp` push, `gpl` pull, `gsw` switch branch, `lg` Lazygit. `git dft` shows a diff by syntax.

`noctra` and Tab shows all commands. Tab also completes themes, languages, stacks and backups.

## kitty

| Keys | Effect |
|---|---|
| Ctrl+Shift+T | new tab in the same folder |
| Ctrl+Shift+Enter | split the window |
| Ctrl+Shift+Minus / Ctrl+Shift+\ | split one above the other / side by side |
| Ctrl+Shift+I or Alt+I | AI side panel on and off |
| Alt+arrow keys | switch between windows |
| Ctrl+Shift+Z | enlarge the window and back |
| Ctrl+Plus / Ctrl+Minus | font size, Ctrl+0 resets it |

## tmux

Every shortcut starts with **Ctrl+A**.

| Then | Effect |
|---|---|
| `c` / `1`–`9` | new window / select a window |
| <code>&#124;</code> / `-` | split side by side / one above the other |
| `h` `j` `k` `l` | move between panes, in upper case: resize |
| `p` / `g` | project / Lazygit as an overlay |
| `t` | floating terminal on and off, it stays (`noctra float`) |
| `N` | notes for the project |
| `b` | type into all panes at once |
| `a` | AI side panel on and off |
| `i` | dashboard with cat and weather |
| `[`, then `v` and `y` | scroll, select, copy |
| `r` | reload the configuration |

## Workspaces, floating terminal and notes

**After a restart of the computer** tmux is empty. Noctra notes every minute where you were:

- **Restoring:** `noctra project` offers it as the first entry for the first half an hour. `noctra workspace restore` works at any time, `noctra workspace` shows the last states, and `noctra workspace restore 2` takes an older one.
- **What comes back:** sessions, windows, layout and folders. Neovim, Vim, Helix, Lazygit, Lazydocker, Yazi, btop, htop and k9s start again, everything else gets a shell.
- **What is not saved:** input, output and the arguments of programs. The files stay on this computer.
- **Switching it off:** `noctra workspace off`. `noctra workspace forget` deletes what was remembered.

**Floating terminal:** Ctrl+A, then `t` opens it above your window, and the same keys hide it. What runs in it goes on. Each session has its own. `exit` ends it.

**Notes:** Ctrl+A, then `N` opens the notes for the project in your editor. `noctra note renew the certificate` adds a line, `noctra note show` shows everything. Outside of projects there is one common file. They are in `~/.local/share/noctra/notes`, not in the repository.

## Neovim

The space bar opens an overview of all commands after a short wait.

| Keys | Effect |
|---|---|
| Space, Space | find a file |
| Space, `f` `g` | find text in the project |
| Space, `f` `b` / `f` `r` | open / recent files |
| Space, `f` `s` / `f` `d` | symbols of the file / errors and warnings |
| Space, `e` | file tree |
| `gd` / `K` | go to definition / documentation |
| Space, `c` `a` / `c` `r` / `c` `f` | action / rename / format |
| Space, `c` `d` / `g` `l` | message at this place / commits |
| Space, `g` `g` / `g` `d` / `g` `h` | Lazygit / show changes / history of this place |
| Space, `t` `t` / `t` `f` / `t` `a` | test at this place / all of the file / all of the project |
| Space, `t` `l` / `t` `o` / `t` `s` | repeat the last test / output / overview |
| F9 or Space, `d` `b` | set and remove a breakpoint, with a condition `d` `B` |
| F5 or Space, `d` `c` | start the program in the debugger, then continue |
| Space, `t` `d` | start the test at this place in the debugger |
| Space, `d` `n` / `d` `i` / `d` `o` | next line / into the function / out of it |
| Space, `d` `v` / `d` `u` / `d` `x` | value under the cursor / view on and off / stop |
| Space, `/` / `x` / `?` | comment the line / close the buffer / search all keys |
| Space, `w` / `q` | save / close |
| Ctrl+H / J / K / L | switch between windows |
| Ctrl+\ | terminal on and off; press Esc twice in it to scroll and copy |

Your own settings belong in `~/.config/noctra/nvim.lua`, for example `vim.g.format_on_save = true`.

Language servers install themselves in the background on first start. `:Mason` shows the progress.
Servers for TypeScript, Python, Rust, Go, Java and Dart can run code from the project. That is why the editor asks on first
opening whether you trust the project. `:NoctraTrust` changes the answer to yes, `:NoctraTrust!` to no.

### Tests and debugging

This works for JavaScript and TypeScript (Vitest, Jest), Python (pytest, unittest), Go and Rust. ✓ and ✗ appear next to the test, the message in the line
with the error. When the program stops, the view shows variables, calls, breakpoints and the output. Noctra downloads the debugger the first time.
Tests and programs run only in projects you trust.
F10 and F11 work as well: next line and into the function. In GNOME Terminal and Ptyxis, F11 switches to full screen instead.

## Commands

| Command | Purpose |
|---|---|
| `noctra` | open the menu |
| `noctra help` / `noctra help topic` | list all commands / guide on one topic, for example `ai` or `git` |
| `noctra guide` | guide with a list of topics |
| `noctra project`, `p` | pick a project and open it in tmux |
| `noctra workspace` / `noctra workspace restore` | show / restore remembered workspaces |
| `noctra note` / `noctra note …` | open the notes for the project / add a line |
| `noctra run`, `nr` | show and run the tasks of the project: `nr test`, `nr build`, `nr start` |
| `noctra env` / `noctra env set NAME` | variables of the project / put a secret into the keyring |
| `noctra db` / `noctra db query SQL` | look into the databases of the project / ask in SQL |
| `noctra new` / `noctra new next shop` | new project from a template |
| `noctra ssh` / `noctra ssh web1` | pick a server / connect with Noctra |
| `noctra ssh --tiles web1 web2` / `--run "uptime" web1 web2` / `--look web1` | several servers side by side / one command for all / show what runs there |
| `noctra speed` | measure the speed of the internet |
| `noctra scene` / `noctra scene saver 10` | living scenes, also as a screensaver |
| `noctra backdrop` / `noctra backdrop off` | moving background behind the text |
| `noctra container` | pick a running container and enter it with Noctra |
| `noctra sync` / `noctra sync add .gitconfig` | keep settings the same on other computers / add another file |
| `noctra ai`, `ai` | AI agent, see below |
| `noctra ai until "just test"` | the AI works until the command passes |
| `noctra commit`, `gcm` | let the AI suggest a commit message for staged changes |
| `noctra theme` | change the theme with a live preview, or directly: `noctra theme dawn` |
| `noctra theme auto` | light and dark with the system |
| `noctra theme new` | design your own theme, Noctra checks the contrast |
| `noctra motion on` / `noctra motion off` | switch animations on or off |
| `noctra dash` / `noctra cat` | live dashboard with all gadgets / only the cat, in the whole window |
| `noctra gadgets` / `noctra gadgets city Hamburg` | switch gadgets on or off / city for the weather |
| `noctra focus 25` / `noctra focus stop` | focus timer with a notification at the end |
| `noctra todo Text` / `noctra todo done 1` | write down a task / tick it off |
| `noctra agenda` / `noctra agenda add` | the appointments of the next two weeks / add a calendar |
| `noctra status` / `noctra status add owner/project` | state of your websites and your CI / watch a website or a GitHub project |
| `noctra gadgets new coffee` / `noctra gadgets test coffee` | create a gadget of your own / try it |
| `noctra notify 30` / `noctra notify off` | notification for commands longer than 30 seconds / switch it off |
| `noctra lang` | change the language |
| `noctra stack` / `noctra stack rust` | show and add programming languages |
| `noctra keys` | shortcuts |
| `noctra doctor` / `noctra doctor --fix` | check the installation / repair what it finds |
| `noctra bench` | measure the start time of the shell |
| `noctra install` | complete or repair the setup, options with `--help` |
| `noctra update` | fetch and install the new version |
| `noctra restore` | list and restore backups |
| `noctra uninstall` | remove it from your configuration |

## Running and creating projects

`noctra run`, short `nr`, shows everything the project can do and runs what you choose. With a name it starts at once: depending on the
project, `nr test` runs for example `pnpm run test`, `cargo test` or `php artisan test`. Just add further arguments: `nr test --watch`.
Noctra finds the right package manager by the lock file. Tasks from `package.json`, `composer.json`, `justfile` and `Makefile` are included.
The list only reads files, code of the project runs once you choose a task.

`noctra new` creates a project with the official template of the framework, plus Git and the version of the language in `mise.toml`. If the
language is missing, Noctra offers to set it up. The project goes into your first project folder, usually `~/Projects`. The templates come from the internet.
Start a fresh Next.js project with `nr dev`, because `nr start` expects `nr build` first there.

## Secrets and .env

A project often needs passwords and keys. With Noctra they can stay in the keyring of the system instead of in a readable file, and `noctra run` hands them to the program when it starts. A `.env` file keeps working, alone or together with the keyring.

| Command | Purpose |
|---|---|
| `noctra env` | names of all variables and where they come from, never the values |
| `noctra env set NAME` | asks for the value and stores it, longer ones like this: `noctra env set KEY <key.pem` |
| `noctra env show NAME` / `noctra env remove NAME` | show a value / delete it |
| `noctra env import` / `noctra env export` | take over `.env` into the keyring / write `.env` from the keyring |
| `noctra env file on` / `noctra env file off` | `noctra run` also loads `.env` / no longer |
| `noctra env run command` | start any command with the variables |
| `noctra env copy folder` | take over from another project, for example after moving the folder |
| `noctra env list` / `noctra env clear` | all projects with variables / delete those of this project |

- **Using .env as before:** You do not have to do anything. Most frameworks read the file themselves. For programs that do not, there is `noctra env file on`, also with another name: `noctra env file .env.local`.
- **Who wins:** what is already set in the shell, then the keyring, then the file.
- **What counts as a project:** the folder with `.git`, without Git the folder in which you saved the variables, with everything below it. If a different project is at the same place later, Noctra asks first.
- **Import:** Your file stays as it is. Delete it yourself once everything runs without it. Values with `$` are taken over literally.
- **Limits:** The keyring protects the values on the disk and from ending up in Git. A program that you start sees them, and other programs under your account can ask an unlocked keyring too. Noctra stores the values on this computer only, `noctra sync` does not copy them.
- **AI agent:** It does not get the variables, not even through `noctra run`. Start without them yourself: `NOCTRA_ENV=0 noctra run`.
- **Where:** GNOME Keyring or KWallet on Linux, the keychain on a Mac, encrypted by Windows in WSL. On a server without a keyring, use `.env`.

## Databases

`noctra db` shows the tables and rows of the databases of a project. It only reads.

| Command | Purpose |
|---|---|
| `noctra db` / `noctra db shop.sqlite` | open the viewer / with a certain database or file |
| `noctra db list` | all databases that were found |
| `noctra db tables` / `noctra db show orders` | the tables / the first rows of one |
| `noctra db query "select …"` | one question in SQL, with `--json` or `--csv` for scripts, `--limit 50` for the number of rows |
| `noctra db explain "select …"` | how the database finds the rows, without asking the question |

With several databases, `--on NAME` picks one of them.

- **What it finds:** SQLite files in the project, addresses such as `DATABASE_URL` and the `DB_…` variables of Laravel from the shell, the keyring and `.env`, and running containers of the project with PostgreSQL, MySQL or MariaDB.
- **Other containers:** They are not opened on their own, only by name: `noctra db NAME`.
- **Passwords stored by the programs:** `noctra db` does not use `~/.mylogin.cnf`. If a line in `~/.pgpass` starts with `*:`, that file does not apply to other servers named by a file of the project. Lines with a fixed host work as long as there is no such line.
- **What it needs:** nothing for SQLite and for databases in Docker or Podman. For a server elsewhere, `psql` or `mariadb` (or `mysql`) has to be installed.
- **Keys:** arrows to move, Enter for the whole row, `s` sorts, `/` searches in all columns, `d` shows the structure, `y` copies, `:` asks in SQL, `?` shows all keys, Esc goes back.
- **Follow references:** `↗` marks columns that point to another table. `f` jumps to the matching row there. In any other column it lists everything connected to the row, including tables that refer to it, with the number of rows. Esc goes back step by step.
- **Plan:** `x` shows how the database finds the rows. Yellow means that a step goes through all rows.
- **To a file:** `e` saves the view with its search and order as CSV or JSON, depending on the ending of the name, up to 100,000 rows. Existing files stay as they are.
- **History:** Ctrl+R shows earlier questions in SQL. Enter asks again, → edits, `*` keeps one for good, `x` deletes. They are stored unencrypted in `~/.local/state/noctra/db`, readable only by you. A question that starts with a space is not stored.
- **Read only:** Noctra accepts one reading question at a time, for servers without a `;` even inside of a text, and tells the database to refuse changes. That protects from mistakes. Functions of the database with other effects still run, so for important data use an account that can only read.
- **Limits:** A question ends after 15 seconds. The password goes through the environment, never into a command line. Noctra does not send a password from your shell or keyring to an address that only stands in `.env`. SQLite can put its helper files `-wal` and `-shm` next to a database.

## Servers and containers

`noctra ssh web1` connects like `ssh web1`, but with the prompt, colours and shortcuts of Noctra. Options of ssh still work,
for example `noctra ssh -p 2222 me@web1`. Without a name you choose from the servers in `~/.ssh/config`.

- **On the server:** Noctra installs nothing and needs no root. Its files are in `~/.cache/noctra-lean`, your files there stay unchanged.
- **Settings of the server** are loaded first. Its own for tmux and Vim stay, and so do starship, Oh My Zsh and Powerlevel10k. Noctra replaces any other prompt, unless you set `NOCTRA_PROMPT=0` there.
- **`local.zsh` is never transferred**, because it can contain secrets.
- **tmux on the server:** Ctrl+A there as well. If you are already in tmux at home, press Ctrl+A twice for the inner one.
- **Several side by side:** `noctra ssh --tiles web1 web2 web3` opens them in one window of tmux. In the list, Tab marks several. Ctrl+A, then `b` types into all of them as long as the frame is red. That works in every split window. Panes that you open afterwards belong to it, also the AI sidebar.
- **One command for all:** `noctra ssh --run "uptime" web1 web2` runs it at the same time and shows the answers in order. The exit code is 1 if it fails on a server. ssh asks for no passwords here, so you need a key.
- **What runs there:** `noctra ssh --look web1`, or Ctrl+O in the list, shows load, memory and disk, your sessions of tmux and screen, and the running containers. Enter opens what you choose. You see containers if your user may use Docker or Podman there without root.
- **Remove:** `noctra ssh --clean web1`
- **If it does not work**, for example with a restricted shell, just use `ssh` there.

`noctra container` does the same for running containers of Podman and Docker. In containers without bash and zsh, such as Alpine, the prompt is simpler.

For dev containers, enter Noctra as dotfiles in VS Code. Every new dev container then starts with prompt, colours and shortcuts:

```json
"dotfiles.repository": "alfavers/noctra"
```

## Internet test

`noctra speed` measures download, upload and how fast an answer arrives, in about 20 seconds.

- **The grade** from A+ to F shows how much longer answers take while the line is full. A bad grade explains why video calls stutter although the line is fast. SQM or QoS in the router often helps.
- **Earlier results:** `noctra speed history` shows how they changed, `noctra speed history clear` deletes them. For scripts there is `--json`.
- **The other side** is the public test service of Cloudflare. It sees your IP address like any website does. Noctra measures only when you start the command, and the results stay on your computer.
- **Amount of data:** the faster the line, the more. 500 Mbit/s need about 250 MB in each direction, and it never gets more than 4 GB in each direction. So do not use it on a small mobile plan.
- **Not too often:** Cloudflare limits how much one address may ask for. After large tests a break of up to an hour can be needed, and Noctra then says how long.
- **Limits:** a proxy is not used, and other downloads at the same time distort the result.

## Scenes and screensaver

`noctra scene` fills the window with a small world that answers the mouse:

| Scene | Mouse | Click |
|---|---|---|
| `pond` koi pond | makes waves | food, and the koi come |
| `space` starflight | steers | jump |
| `fire` camp fire | is the wind | sparks |
| `fireworks` fireworks | – | sends a rocket there |
| `aurora` northern lights | fireflies follow it | shooting star |
| `code` code rain | keeps the characters away | sends a ring through them |

- **Keys:** ← and → change the scene, 1 to 6 choose directly, Space clicks at a random place, `q` quits.
- **Screensaver:** `noctra scene saver 10` starts a random scene after 10 minutes without a key, `noctra scene saver off` switches it off. At first it is off. Any key and any movement of the mouse ends it. Programs go on behind it. A lock of your own in tmux or your own `TMOUT` in zsh stays, and then it does not start there.
- **No lock:** it asks for no password. Use your system to lock the screen.
- **Where it starts:** always in tmux, otherwise only while the shell waits for a command. Outside of tmux a new setting applies in new windows.
- **Colours** come from your theme. With animations off (`noctra motion off`) there is one still picture. On battery and over SSH there are fewer pictures per second.

## Moving background

`noctra backdrop` puts a moving picture behind the text, in the colours of your theme: `aurora` northern lights, `space` star clouds, `pond` water, `snow` snow, `embers` embers.

- **Setting it:** `noctra backdrop` opens a selection, and the window shows it at once. `noctra backdrop space soft` does it directly, the strengths are `soft`, `normal` and `strong`. `noctra backdrop off` switches it off. At first it is off.
- **Where it works:** in kitty from 0.49 on and in Ghostty, also with tmux and Neovim inside. Ghostty reads the setting again with Ctrl+Shift+, and on a Mac with Cmd+Shift+,. Other terminals such as Ptyxis or GNOME Terminal cannot do this, `noctra scene` is there for them.
- **Load:** the graphics card draws it. In kitty the picture moves only while you work in the window or a program prints something there, then it stands still and costs nothing. On battery it costs running time, so `off` is better there.
- **Readability:** the brightness has a fixed limit, text, bars and selections stay as they are. Pale comments are easiest to read with `soft` and hardest with `strong`. With `noctra motion off` it is a still picture.

## Several computers

`noctra sync` keeps theme, language, name, programming languages, AI model, `local.zsh` and the settings of yazi and btop the same on all computers.

1. **First computer:** `noctra sync`. If you are signed in to GitHub with `gh`, Noctra creates the private repository `noctra-sync` there. Otherwise: `noctra sync setup` with the address of an empty Git repository.
2. **Key:** `noctra sync key` shows it. Keep it in your password manager. Without it nobody can read the data, not even you.
3. **Another computer:** `noctra sync` there as well, then paste the key.

After that, `noctra sync` on each computer is enough whenever you have changed something.

- **Encrypted:** `age` encrypts everything on your computer. The repository holds only one unreadable file.
- **More files:** `noctra sync add ~/.gitconfig` adds files or folders from your home folder, `noctra sync remove` takes them out.
- **Never included** are the AI keys and the memory of the AI. Noctra leaves out typical files with private keys and passwords, even in folders you added. It does not recognise passwords in other files.
- **Changed on two computers:** Noctra shows the difference and asks. You find everything overwritten with `noctra restore`.
- **Deleting:** If you delete a synchronised file or a theme, the next `noctra sync` asks whether it should disappear from the other computers too. With no it comes back. If another computer has changed it in the meantime, it stays. You find what was deleted there with `noctra restore`. All computers need Noctra 1.28 for this. If something is only missing because a disk is not connected, stop with Ctrl+C. `noctra sync remove` takes an entry out of the synchronisation altogether, the files then stay on every computer.
- **Stop:** `noctra sync off`

## Your own theme

`noctra theme new` opens an assistant. You choose background and accent, Noctra finds the other colours. A picture shows prompt, code and diff while you change them, and next to every colour is its contrast.

- **Readable:** Text needs a contrast of 7:1 on the background, the other colours 4.5:1. ✗ marks what is hard to read, `f` repairs it with the smallest possible change. **Contrast: high** asks for 7:1 (WCAG AAA) in all colours, on selections and highlighted words 4.5:1.
- **Keys:** ←→ changes, `+` `-` for lightness, `<` `>` for strength, Enter takes a colour such as `#7fb0ff`, `z` rolls the dice, `u` goes back, `s` saves.
- **From another terminal:** `noctra theme import Dracula.conf` reads themes of kitty, Ghostty and Windows Terminal (JSON).
- **Without questions:** `noctra theme new sea --background '#0a1a20' --accent '#ff9966'`, also with `--light`, `--soft`, `--strong` or `--contrast`.
- **Check:** `noctra theme check sea` lists the contrast of all colours, `--fix` repairs them. Also: `noctra theme edit sea`, `noctra theme remove sea`.
- **Share:** A theme is the file `~/.config/noctra/themes/sea.theme`. It holds only colours, nothing in it is run. `noctra sync` takes it to your other computers. If you remove a theme, the next sync asks whether it should disappear there too.

## Light, dark and high contrast

`noctra theme auto` switches the theme between light and dark with the system. If your current theme is dark, it stays the dark one, a light one stays the light one.
Choose both at once like this: `noctra theme auto dawn velvet`. A fixed theme such as `noctra theme night` ends the switching.

- **High contrast:** `contrast-dark` and `contrast-light`. Every text colour reaches at least 7:1 (WCAG AAA) on the background and in changed lines. Highlighted words and selections have at least 4.5:1.
- **Contrast switched on in the system:** with `auto`, Noctra then takes the contrast themes by itself.
- **Open windows:** tmux, Neovim and kitty change at once, open shells at their next prompt.
- **How it works:** Linux and macOS report the change through a small service that `auto` sets up. In WSL and without a service, Noctra looks whenever a shell opens.

## Programming languages

`noctra stack` shows and adds environments. For another version in one project, run `mise use node@24` there.
The version is recorded in `mise.toml` and becomes active when you enter the folder.

| Environment | Contains |
|---|---|
| `node`, `deno` | JavaScript and TypeScript, with pnpm and Bun or with Deno |
| `python`, `ruby`, `php` | Python, Ruby, PHP with Composer |
| `go`, `rust`, `zig`, `cpp` | Go, Rust, Zig, CMake and Ninja for C and C++. The C compiler comes from the system |
| `java`, `kotlin`, `dotnet`, `swift` | Java, Kotlin with Gradle, .NET with C#, Swift |
| `flutter` | Flutter and Dart |
| `infra`, `cloud` | OpenTofu and Helm, kubectl, k9s and lazydocker |

Neovim sets up language servers and syntax colours for them itself. It finds frameworks in `package.json`: Vue, Nuxt, Svelte, Astro,
Angular, Tailwind CSS, Prisma, GraphQL and Biome. Their language server arrives with the first project you trust. React, Next.js, Django,
Laravel, Rails and Spring use the language server of their language. Space, then `cf` formats with the Prettier of the project, otherwise with Biome, Ruff or the language server.

## Animations

In every terminal: a light over the logo in a new tab and in the menu, movement in Neovim and the display of the AI. Only kitty has the cursor trail.
`noctra motion off` switches everything off, `noctra motion on` on again.
Without your own choice, the setting of your system for reduced motion counts. Open Neovim windows follow at once.

## Gadgets

`noctra dash` or Ctrl+A, then `i` opens the dashboard: clock, weather, processor, memory, network, graphics card, battery, storage, focus, tasks, music, your commits, calendar, busy programs, containers, world clock and GitHub. Small values are also at the top of tmux and below the greeting.

A cat lives there. It runs when the processor has a lot to do, dances to music, works along while you focus, sleeps at night, gets tired with an empty battery and jumps after a commit. Behind it you see the real weather of your city with rain, snow, fog or a thunderstorm, and without a city the season.

- **On and off:** `noctra gadgets` shows all of them to switch, in the dashboard press `e`. Directly: `noctra gadgets off cat media`, `noctra gadgets bar off` for tmux, `noctra gadgets welcome off` for the greeting and `noctra gadgets off` for everything.
- **Fine or economical:** `noctra gadgets quality high` draws cat and sky with twice the resolution and more smoothly, `eco` with larger points and less computing time. `auto` takes fine, and economical on battery and over SSH. In the dashboard the key `h` switches.
- **Weather:** only after `noctra gadgets city Hamburg`. Open-Meteo.com then receives the name for the search and afterwards only the position, rounded to about one kilometre. `noctra gadgets city off` deletes it, `noctra gadgets unit f` shows Fahrenheit. Weather data: Open-Meteo.com, CC BY 4.0.
- **Appointments:** `noctra agenda add` asks for a calendar file, a folder with such files or the private address of a calendar (iCal, `https://…`), as Google, Outlook, iCloud and Nextcloud offer it. Noctra reads it every 15 minutes and never changes anything in it. The address is like a password: it stays in `~/.config/noctra/calendars.txt`, only you can read this file, and `noctra sync` leaves it out. tmux shows only the time of the next appointment, never its title.
- **GitHub:** is off at first. `noctra gadgets on github` shows open pull requests through your signed-in `gh`.
- **Status:** `noctra status add example.com` watches a website, `noctra status add owner/project` the CI of a GitHub project through your signed-in `gh`, also when the CI runs elsewhere and only reports to GitHub. Noctra asks every 5 minutes while tmux with its bar or the dashboard is open. If something fails, it looks a second time before a notification tells you, and another one when it works again. The card also warns 14 days before a certificate ends. `noctra status` ends with code 1 if something is down and with 3 if it could not find out, which is handy in scripts. The addresses stay in `~/.config/noctra/status.txt` on this computer.
- **World clock:** `noctra gadgets world America/New_York Asia/Tokyo`.
- All other values stay on your computer. Some do not exist everywhere: music only on Linux, the temperature of the processor not on macOS.
- The gadgets need `python3`. With `noctra motion off` the picture stands still.

## Gadgets of your own

`noctra gadgets new coffee` creates a small program in `~/.config/noctra/gadgets`, `noctra gadgets test coffee` runs it and shows the card and all errors. It may be written in any language.

- What it prints becomes the card. The first line is also the short text for tmux and the greeting. A tab puts the rest of a line to the right.
- `:green Text` colours a line (red, orange, yellow, green, cyan, blue, purple, pink, muted), `:bar 70` draws a bar in percent, `:graph 1 4 2 8` a curve.
- Comments at the top of the file decide how it is shown: `noctra-title`, `noctra-icon`, `noctra-every` (`30s`, `5m`, `1h`), `noctra-bar: on` for tmux and `noctra-greeting: on` for the greeting.
- Such a program runs with your rights, so only add what you trust. Noctra starts only programs that belong to you and that nobody else can change, and stops them after 20 seconds. `noctra sync` does not copy them.
- Without output there is no card. `noctra gadgets off coffee` switches it off, and an open dashboard finds a new gadget after a restart.

## Notifications

When a command took longer than 20 seconds and its window is not in sight, a notification tells you that it is done or has failed. `noctra notify 60` changes the time, `noctra notify off` switches it off, `noctra notify test` sends one.

- It names the program only, for example `just test`, never options, file names or anything after them.
- Editors, `ssh`, `less` and other programs you work in stay silent, as does everything you end with Ctrl+C. More of them: `NOCTRA_QUIET=(name)` in `~/.config/noctra/local.zsh`.
- Over SSH, your own terminal shows it: kitty, Foot, iTerm2, Ghostty and WezTerm can do that.
- A terminal that does not reveal whether its window is in front always gets the notification. On a Mac, Noctra then looks which program is in front.

## Terminals

Noctra sets up each of these terminals it finds during `noctra install`. Installed one later? `noctra install --config-only`.

| Terminal | After the setup |
|---|---|
| kitty | nothing to do |
| iTerm2 | the setup offers **Noctra** as the default, later `noctra doctor --fix` does it. Then restart iTerm2. Your profiles stay as they are |
| Ghostty | open tabs follow the theme at the next prompt, except inside tmux or with colours of your own. Otherwise reload the configuration: Ctrl+Shift+, on Linux, Cmd+Shift+, on macOS |
| WezTerm, Alacritty | nothing to do, theme changes work at once |
| GNOME Terminal | the setup offers to make **Noctra** the default, later `noctra doctor --fix` does it. Theme changes work at once |
| Ptyxis (Fedora), not as Flatpak | like GNOME Terminal, and Noctra also changes the font. In Ptyxis it counts for all profiles |
| Foot, Terminator | nothing to do, new windows use Noctra. If you have set up Terminator before, right-click and choose **Noctra** under Profiles |
| Konsole, Tilix, COSMIC Terminal | run `noctra doctor --fix` in that terminal, then open a new tab. Konsole shows a new theme only after a restart |
| Xfce Terminal 1.1 or newer | like Konsole. It has no profiles, so Noctra changes the settings themselves and restores them when you uninstall |
| macOS Terminal | like iTerm2, but without a restart, if you run the setup in this terminal. From macOS 26 on, older ones do not show all colours. Terminal keeps the colours of a loaded profile. If you change a theme of your own, Noctra offers to load it again. By hand: first delete the profile in the settings, then open the file, otherwise you get a second profile with a 1 behind its name. Open windows change to the default profile |
| Windows Terminal | restart it and open **Noctra (Ubuntu)** in the list of profiles, see below |

If you already have your own configuration for WezTerm, or your own `[general]` section in Alacritty, the setup shows the line you
need to add. Convert an old `alacritty.yml` with `alacritty migrate` first. In these terminals Ctrl+Shift+I opens the AI as a side panel, in narrow windows below 110 columns in the whole window.
Foot knows both; in the other Linux terminals and in Windows Terminal use Alt+I, in the Terminal of macOS `noctra ai side`. Outside of tmux, Noctra opens a tmux session for it, which ends with the shell.
On a Mac, iTerm2, Ghostty, WezTerm, kitty and Terminal have been tested on macOS 27 with Apple Silicon.

### Windows Terminal with WSL 2

Noctra runs inside WSL. If you do not have it yet, open PowerShell as administrator, run `wsl --install -d Ubuntu` and restart Windows.
Then in PowerShell, without administrator rights:

```powershell
irm https://raw.githubusercontent.com/alfavers/noctra/main/install.ps1 -OutFile install.ps1
powershell -ExecutionPolicy Bypass -File .\install.ps1
```

The first line only downloads the script, so you can read it first. `Bypass` applies to this one call only. If you are already inside WSL, the normal installation there is enough.

- **Font:** If it is missing after restarting Windows Terminal, sign out of Windows and in again.
- **AI side panel:** Alt+I, in tmux also Ctrl+A, then a.
- **Clipboard:** `y` in Neovim copies to Windows, Ctrl+Shift+V pastes from Windows.
- **API keys:** Windows encrypts them for your Windows user. They are stored in `~/.config/noctra/keys`.
- **Auto mode:** Commands still ask in WSL, the sandbox is not enabled there yet.

This way has not been tested on a real Windows computer yet.

## AI

`noctra ai setup` sets up the provider, `noctra ai` starts the conversation, `noctra ai "question"` runs a single task.
Answers appear paragraph by paragraph as they are written. Ctrl+C stops the agent. `noctra ai forget` deletes the stored keys.

**Ollama:** `noctra ai setup ollama` uses a model on your own computer, without a key and without costs. Your code and your questions
stay there. Install Ollama from ollama.com and load a model that can use tools, for example `ollama pull qwen3:8b`. The setup only
offers suitable models, and none that Ollama runs in its cloud. Small models make more mistakes than the large ones of the
providers, so check their changes carefully. Without a graphics card an answer can take minutes. Noctra uses a context of 32,768
tokens, `OLLAMA_CONTEXT_LENGTH=65536` allows longer conversations and needs more memory. The agent needs a model with at least 8,192.
`OLLAMA_HOST` names another address. If it is another computer, it needs https, and your code goes there.

**Side panel:** Ctrl+Shift+I or Alt+I opens and closes it, in tmux also Ctrl+A and then a. `noctra ai side`
does the same. The agent keeps working while the panel is closed, only `/exit` ends it. Every project has its own conversation.

| In the conversation | Effect |
|---|---|
| `/auto` | auto mode on and off |
| `/until command` | work until this command passes; `/until off` ends that |
| `/undo` | take back the file changes of the last task |
| `/compact` | summarize the conversation; you can add what matters |
| `/sessions` | show all conversations of this project with number, date and model |
| `/resume [no.]` | continue the last or the chosen conversation, provider and model must be the same |
| `/rename [no.] name` | rename this or the chosen conversation |
| `/delete no.` | delete a conversation for good, after a question |
| `/memory` | show the notes |
| `/remember text` | remember for this project, with `user:` in front for all projects |
| `/forget 2` | remove note 2 |
| `/new`, `/help`, `/exit` | new conversation, help, quit |

**Auto mode:** The agent saves changes without asking. Commands run in a sandbox without network on a copied view of the
project, then the changed files are taken over. `/undo` takes them back as well. You are still asked

- for files that start programs by themselves, for example `mise.toml`, Git hooks or dotfiles,
- for more than 2000 changed files or 100 MB at once,
- if a command fails in the sandbox or needs more, for example `npm install` or `git commit`. Then nothing of it is
  taken over, and you decide whether it may run normally.

The sandbox needs Linux and Bubblewrap 0.11 or newer. Without it, also on macOS, every command asks. Code the agent has written
runs with your permissions as soon as you or one of your programs starts it, for example an editor or a service that
watches files. Look at the changes with `gd` first.

**Memory:** The agent suggests what it would like to remember and saves it only with your consent. The notes are
readable files in `~/.config/noctra/memory`. Passwords and keys do not belong there.

**Long conversations** are summarized automatically. After every answer you see how full the context is. All conversations
are stored unencrypted in `~/.local/state/noctra/ai`.

### Work until it really runs

`noctra ai until "just test"` lets the AI work in rounds: change, check, improve. You can add a task: `noctra ai until "just test" "Add a search"`. In a conversation `/until just test` does the same, and then applies to every further request.

- **Noctra checks itself:** Noctra starts the command, not the AI. Only its result ends the work, not what the AI says.
- **Limits:** it ends after 8 rounds, or as soon as the AI changes nothing more. `/undo` takes back the changes of all rounds at once.
- **Consent:** changes ask as always, `a` allows all of them. The check runs in the sandbox, because the AI may have written what starts there. If it does not pass, or there is no sandbox, Noctra asks once whether this command may run normally.
- **Changed tests:** if the AI changed tests as well, the end says so. Look at them, because a test can also be passed by weakening it.
- **Cost:** every round is a new request to your provider.

Without `/until` too, every request with changes ends with the last command that passed afterwards, or with the note that the changes are not checked. Files that a normally allowed command changes or deletes itself are not counted.

## Customize

| What | Where |
|---|---|
| Aliases, variables, your own functions | `~/.config/noctra/local.zsh` |
| More project folders | `projects=/home/me/Projects:/srv/code` in `~/.config/noctra/settings.conf` |
| kitty, tmux, Git | in the respective file below the Noctra block |
| yazi | `~/.config/noctra/yazi/yazi.toml`; plugins from `ya pkg` are kept |
| Turn off the welcome screen | `export NOCTRA_WELCOME=0` in `~/.zshenv` |

Your own configurations for Neovim, yazi, btop and Lazygit take precedence over those of Noctra.

## If something is stuck

| Problem | Solution |
|---|---|
| Unclear error | `noctra doctor` names the cause and the command |
| Symbols appear as boxes | choose the font *JetBrainsMono Nerd Font* in the terminal; in kitty it is already set |
| Bring back an old file | `noctra restore` |
| The shell starts slowly | `noctra bench`, then check `local.zsh` |
