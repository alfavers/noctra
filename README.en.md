# Noctra

The terminal for people who build: Zsh, kitty, tmux, Neovim, an AI agent and more than 30 developer tools that fit together.
If you prefer GNOME Terminal, Ptyxis, iTerm2, the macOS Terminal, Ghostty, WezTerm, Alacritty, Foot, Konsole, Tilix, Terminator, Xfce Terminal, COSMIC Terminal or Windows Terminal, they get the same theme.
One script sets everything up. [Deutsche Version](README.md)

![Menu](docs/images/menu.png)

## Installation

```sh
git clone https://github.com/alfavers/noctra.git && cd noctra && ./install.sh
```

Then open kitty. You need Linux or macOS with `git` and `curl`. On Windows, Noctra runs in WSL 2, see the
[manual](docs/manual.en.md#windows-terminal-with-wsl-2). It has not been tried on real Windows or on a Mac with iTerm2 or Terminal yet.
All tools go into your home directory. Root is only used for missing system packages and the login shell, and the command is shown first. See `./install.sh --help` for options.

## Use

`noctra` opens the menu, `noctra run` starts, tests and builds any project, `noctra new` creates one from more than 20 templates, `noctra guide` a guide with examples, `noctra keys` the shortcuts and `noctra help` lists all commands.

Everything in detail is in the manual: [Deutsch](docs/manual.de.md) · [English](docs/manual.en.md) · [Français](docs/manual.fr.md) · [Español](docs/manual.es.md) · [Italiano](docs/manual.it.md) · [Português](docs/manual.pt.md) · [Türkçe](docs/manual.tr.md)

![Editor, diff, Lazygit and file manager in one theme](docs/images/tools.png)

![Night, Aurora, Velvet and Dawn](docs/images/themes.png)

`noctra theme auto` follows the light and dark mode of the system. Two more themes have high contrast (WCAG AAA).

## AI agent

`noctra ai setup` selects **Claude**, **OpenAI**, **Mistral** or your existing **Claude Code** login. API keys stay in the
system keyring or in `ANTHROPIC_API_KEY`, `OPENAI_API_KEY` and `MISTRAL_API_KEY`. In WSL, Windows encrypts them.

![AI side panel next to the editor](docs/images/side.png)

![Agent](docs/images/agent.png)

- Ctrl+Shift+I opens it as a side panel. It keeps working while the panel is closed.
- It has a memory and summarizes long conversations.
- Every conversation is saved. `/sessions` shows them all to open, rename and delete.
- In auto mode (`/auto`) it works on its own. Its commands then run in a sandbox without network (Linux only).
- The agent only reads inside the project folder. Files such as `.env` and private keys are blocked.
- Every change is shown as a diff and every command in plain text. Both need your consent, except in auto mode.
- A confirmed command runs with your permissions and is not limited to the project folder.
- Content the agent reads is sent to the provider you chose.
- **Alt+A** turns text in the command line into a command without running it.

## Your own settings

Noctra only writes a marked block at the top of your files. Everything below it is yours and wins.
Put your own Zsh settings into `~/.config/noctra/local.zsh`.

## Development

`just check` runs every check. A new language is one file in `locales/`, a new theme one file in `themes/`.

## License

Copyright 2026 Hadi Mortazavi. The [PolyForm Internal Use License 1.0.0](LICENSE.md) applies: you may use Noctra and adapt it for
yourself or your company, but you may not distribute it, changed or unchanged. In addition, personal use is permitted under the
same terms. The source is available to read, but Noctra is not open source software.
