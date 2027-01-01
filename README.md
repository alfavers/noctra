# Noctra

The terminal for people who build: Zsh, kitty, tmux, Neovim, an AI agent and more than 30 developer tools that fit together.
If you prefer GNOME Terminal, Ptyxis, iTerm2, the macOS Terminal, Ghostty, WezTerm, Alacritty, Foot, Konsole, Tilix, Terminator, Xfce Terminal, COSMIC Terminal or Windows Terminal, they get the same theme.
One script sets everything up. [Deutsche Version](README.de.md)

![Scenes, dashboard, database and themes in 40 seconds](docs/images/demo.gif)

## Installation

```sh
git clone https://github.com/alfavers/noctra.git && cd noctra && ./install.sh
```

Then open kitty. You need Linux or macOS with `git` and `curl`. On Windows, Noctra runs in WSL 2, see the
[manual](docs/manual.en.md#windows-terminal-with-wsl-2). It has not been tried on real Windows yet.
All tools go into your home directory. Root is only used for missing system packages and the login shell, and the command is shown first.

| Option | Effect |
|---|---|
| `--yes` | answer every question with yes |
| `--lang de\|en\|es\|fr\|it\|pt\|tr` | language |
| `--theme night\|aurora\|velvet\|ember\|dawn\|contrast-dark\|contrast-light` | theme |
| `--stacks node,python,go` | programming languages: `node`, `python`, `go`, `rust`, `java`, `flutter`, `cloud` |
| `--name Hadi` | name in the greeting |
| `--no-desktop` | without kitty and the font, for example on a server |
| `--config-only` | only the configuration, without downloads |

## Use

![Menu](docs/images/menu.png)

`noctra` opens the menu. Everything also works directly:

| Command | Purpose |
|---|---|
| `noctra ai` | AI agent in the current project |
| `noctra project` or `p` | pick a project, open tmux with editor, shell and Lazygit |
| `noctra run test` or `nr test` | start, test or build a project, whatever its language |
| `noctra env set NAME` | keep secrets of a project in the keyring, `noctra run` hands them over. `.env` files keep working, `noctra env import` takes them in |
| `noctra db` | look into the databases of the project, follow references between tables, read only: SQLite, PostgreSQL, MySQL and MariaDB, also in containers |
| `noctra new next shop` | new project from one of more than 20 templates |
| `noctra workspace` | brings sessions, windows and folders of tmux back after a restart |
| `noctra note` | notes for each project, in tmux with Ctrl+A, then `N` |
| `noctra float` | floating terminal that stays, in tmux with Ctrl+A, then `t` |
| `noctra scene` | living scenes that answer the mouse: koi pond, starflight, camp fire, fireworks, northern lights, code rain; also as a screensaver |
| `noctra backdrop` | moving background behind the text, in kitty and Ghostty: northern lights, star clouds, water, snow, embers |
| `noctra speed` | internet test with live curves, a grade for answers under load, and a history |
| `noctra ssh web1` | to a server, with prompt, colours and shortcuts; `--tiles` opens several side by side, `--run` sends one command to all, `--look` shows what runs there |
| `noctra container` | the same for running containers |
| `noctra sync` | keep settings and files the same on other computers, encrypted, deletions included |
| `noctra guide` | guide with examples |
| `noctra dash` | live dashboard with weather, computer, tasks and a cat, `noctra cat`: only the cat |
| `noctra gadgets` | switch each gadget on or off, `noctra gadgets city Hamburg`: city for the weather, `noctra gadgets quality high` or `eco`: fine or economical |
| `noctra focus 25` | focus timer |
| `noctra todo Text` | write down a task |
| `noctra agenda` | your appointments, `noctra agenda add`: calendar file or the private address of a calendar |
| `noctra status add example.com` | watches your websites, `noctra status add owner/project`: the CI of a GitHub project |
| `noctra gadgets new coffee` | a gadget of your own: any program, what it prints becomes a card |
| `noctra notify 30` | notification when a command took longer than 30 seconds and you are looking at something else, `off` switches it off |
| `noctra theme` | change the theme with a live preview, `noctra theme auto`: light and dark with the system |
| `noctra theme new` | design your own theme, Noctra checks the contrast |
| `noctra motion off` | switch animations off |
| `noctra lang` | change the language |
| `noctra stack rust` | add a programming language |
| `noctra commit` | let the AI suggest a commit message |
| `noctra keys` | shortcuts |
| `noctra doctor --fix` | check the installation and repair it |
| `noctra bench` | measure the start time |
| `noctra install` | complete or repair the setup |
| `noctra update` | update |
| `noctra restore` | list backups and bring them back |
| `noctra uninstall` | remove Noctra from your configuration |

![Moving backgrounds](docs/images/backdrop.png)

`noctra backdrop`: northern lights, star clouds, water and embers behind the text, in kitty and Ghostty

Everything in detail is in the manual: [Deutsch](docs/manual.de.md) · [English](docs/manual.en.md) · [Français](docs/manual.fr.md) · [Español](docs/manual.es.md) · [Italiano](docs/manual.it.md) · [Português](docs/manual.pt.md) · [Türkçe](docs/manual.tr.md)

![Editor, diff, Lazygit and file manager in one theme](docs/images/tools.png)

![Night, Aurora, Velvet and Dawn](docs/images/themes.png)

`noctra theme auto` follows the light and dark mode of the system. Two more themes have high contrast (WCAG AAA).

![The assistant for your own theme with preview and contrast](docs/images/theme-new.png)

`noctra theme new` designs your own theme: you choose background and accent, Noctra finds the other colours and checks that everything stays readable. `noctra theme import` reads themes of kitty, Ghostty and Windows Terminal.

## Gadgets

![Dashboard with cat, weather and computer](docs/images/dash.png)

`noctra dash` shows clock, weather, processor, memory, network, battery, focus timer, tasks, appointments, music, your commits, calendar and more.
Small values are also in tmux and below the greeting. The cat knows what is going on, and behind it rain or snow falls as it does
where you are. `noctra gadgets` switches each one on or off, and you choose between a fine and an economical picture. The weather comes from Open-Meteo.com, only after you name a city.

## AI agent

`noctra ai setup` selects **Claude**, **OpenAI**, **Mistral**, your existing **Claude Code** login or a model on your own computer
with **Ollama**, without a key and without costs. API keys stay in the
system keyring or in `ANTHROPIC_API_KEY`, `OPENAI_API_KEY` and `MISTRAL_API_KEY`. In WSL, Windows encrypts them.

![AI side panel next to the editor](docs/images/side.png)

![Agent](docs/images/agent.png)

- Ctrl+Shift+I or Alt+I opens it as a side panel. It keeps working while the panel is closed.
- It has a memory and summarizes long conversations.
- Every conversation is saved. `/sessions` shows them all to open, rename and delete.
- `noctra ai until "just test"` works in rounds until the command really passes. Noctra runs it itself, and unchecked changes are marked.
- In auto mode (`/auto`) it works on its own. Its commands then run in a sandbox without network (Linux only).
- The agent only reads inside the project folder. Files such as `.env` and private keys are blocked.
- Every change is shown as a diff and every command in plain text. Both need your consent, except in auto mode.
- A confirmed command runs with your permissions and is not limited to the project folder.
- Content the agent reads is sent to the provider you chose. Its terms and prices apply.
- **Alt+A** turns text in the command line into a command without running it.

## Your own settings

Noctra only writes a marked block at the top of your files. Everything below it is yours and wins.
Put your own Zsh settings into `~/.config/noctra/local.zsh`. If you have your own `~/.config/nvim`, it stays active.

## Development

`just check` runs every check. `./install.sh --dev` uses the checkout directly.
A new language is one file in `locales/`, a new theme one file in `themes/`; the tests check both.

Documents: [Manual](docs/manual.en.md) · [Changes, in German](CHANGELOG.md)

## License

Copyright 2026 Hadi Mortazavi. The [PolyForm Internal Use License 1.0.0](LICENSE.md) applies: you may use Noctra and adapt it for
yourself or your company, but you may not distribute it, changed or unchanged. In addition, personal use is permitted under the
same terms. The source is available to read, but Noctra is not open source software.
