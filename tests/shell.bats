load helper

@test "zsh starts silently without any tool installed" {
  noctra install --config-only
  PATH=/usr/bin:/bin run zsh -d -ic exit </dev/null
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "user settings are loaded and never overwritten" {
  noctra install --config-only
  echo 'export MINE=42' >"$HOME/.config/noctra/local.zsh"
  noctra install --config-only
  run zsh -d -ic 'print $MINE' </dev/null
  [ "$output" = 42 ]
}

@test "every theme and language produces valid welcome data" {
  for lang in de en es fr; do
    noctra lang "$lang"
    for theme in aurora dawn ember night velvet; do
      noctra theme "$theme"
      run zsh -fc 'source ~/.cache/noctra/strings.zsh && print ${#_noctra_colors} && [[ -n $_noctra_t[morning] ]]'
      [ "$status" -eq 0 ]
      [ "$output" = 9 ]
    done
  done
}

@test "every shell keeps its own PATH" {
  noctra install --config-only
  for dir in venv-a venv-b; do
    PATH=$HOME/$dir:$PATH run zsh -d -ic 'print $PATH' </dev/null
    [[ $output == *"$HOME/$dir"* ]]
  done
  [[ $output != *venv-a* ]]
}

@test "globbing stays standard" {
  noctra install --config-only
  mkdir g && touch g/.env g/seen
  run zsh -d -ic 'cd g; print *; print HEAD^' </dev/null
  [ "$output" = "$(printf 'seen\nHEAD^')" ]
}

@test "an update keeps the choice of a server installation" {
  noctra install --config-only --no-desktop
  noctra install --config-only
  grep -qx desktop=0 "$HOME/.config/noctra/settings.conf"
}

@test "a name with quotes cannot break the shell" {
  noctra install --config-only --name "x'\$(touch $HOME/pwned)\"y"
  zsh -fc 'source ~/.cache/noctra/strings.zsh'
  [ ! -e "$HOME/pwned" ]
}

@test "the menu falls back to the help text without a terminal" {
  run noctra </dev/null
  [ "$status" -eq 0 ]
  [[ $output == *Usage* ]]
}

@test "personal yazi and lazygit files win, also in nested shells" {
  noctra install --config-only
  show='print "$YAZI_CONFIG_HOME|$LG_CONFIG_FILE"'
  run zsh -d -ic "$show" </dev/null
  [[ $output == *"/noctra/yazi|"*/lazygit.yml ]]
  export YAZI_CONFIG_HOME=${output%%|*} LG_CONFIG_FILE=${output##*|}
  mkdir -p "$HOME/.config/yazi" "$HOME/.config/lazygit"
  : >"$HOME/.config/lazygit/config.yml"
  run zsh -d -ic "$show" </dev/null
  [[ $output == "|"*"/lazygit.yml,$HOME/.config/lazygit/config.yml" ]]
}

@test "yazi settings survive a theme change" {
  noctra install --config-only
  echo '# mine' >>"$HOME/.config/noctra/yazi/yazi.toml"
  noctra theme ember
  grep -qx '# mine' "$HOME/.config/noctra/yazi/yazi.toml"
}

@test "md uses the Markdown style of the theme" {
  noctra install --config-only
  printf '#!/bin/sh\necho "$*"\n' >"$HOME/glow"
  chmod +x "$HOME/glow"
  run zsh -d -ic 'path=($HOME $path); md README.md' </dev/null
  [[ $output == *"-s $HOME/.cache/noctra/theme/glow.json README.md" ]]
}

@test "completion knows commands, themes and stacks" {
  noctra install --config-only
  cat >"$HOME/complete.zsh" <<'EOF'
zmodload zsh/zpty
zpty t "TERM=xterm-256color zsh -d -i"
zpty -r -m t out '*2004h*'
zpty -w -n t $'noctra theme vel\t'
zpty -r -m t out '*velvet*'
zpty -w -n t $'\x15noctra benc\t'
zpty -r -m t out '*bench*'
print complete
EOF
  run timeout 30 zsh -f "$HOME/complete.zsh"
  [ "$output" = complete ]
}

@test "projects: last used first, with branch and none without repositories" {
  command -v fd >/dev/null || skip "fd is missing"
  noctra install --config-only
  run noctra project </dev/null
  [[ $output == *"$HOME/Projects"* ]]
  for name in old new; do git init -q -b "topic-$name" "$HOME/Projects/$name"; done
  touch -t 202001010000 "$HOME/Projects/old/.git"
  run bash -c 'NOCTRA_HOME=$ROOT; for l in env i18n ui project; do . "$ROOT/lib/$l.sh"; done; _project_items'
  [[ ${lines[0]} == "$HOME/Projects/new"*topic-new* && ${lines[1]} == "$HOME/Projects/old"*topic-old* ]]
}

@test "looking at a hostile repository runs none of its programs" {
  for lib in partial signed; do
    git init -q "$HOME/Projects/$lib"
    printf '#!/bin/sh\ntouch "%s/pwned-%s"\nexit 1\n' "$HOME" "$lib" >"$HOME/$lib.sh"
    chmod +x "$HOME/$lib.sh"
  done
  cd "$HOME/Projects/partial"
  git config extensions.partialClone origin
  git config remote.origin.url "$HOME/Projects/signed"
  git config remote.origin.promisor true
  git config remote.origin.uploadpack "$HOME/partial.sh"
  git config protocol.file.allow always
  printf '%040d\n' 1 >".git/$(git symbolic-ref HEAD)"
  cd "$HOME/Projects/signed"
  tree=$(git write-tree)
  commit=$(printf 'tree %s\nauthor a <a@b> 1 +0000\ncommitter a <a@b> 1 +0000\ngpgsig -----BEGIN PGP SIGNATURE-----\n \n x\n -----END PGP SIGNATURE-----\n\nm\n' "$tree" | git hash-object -t commit -w --stdin)
  git update-ref HEAD "$commit"
  git config log.showSignature true
  git config gpg.program "$HOME/signed.sh"
  # Both traps work with plain git ...
  git -C "$HOME/Projects/partial" log -1 >/dev/null 2>&1 || true
  git log -1 >/dev/null 2>&1 || true
  [ -e "$HOME/pwned-partial" ] && [ -e "$HOME/pwned-signed" ]
  rm "$HOME"/pwned-*
  # ... and not in Noctra.
  cd "$HOME"
  for lib in partial signed; do noctra _project "$HOME/Projects/$lib" >/dev/null; done
  noctra _card project >/dev/null 2>&1 || true
  [ ! -e "$HOME/pwned-partial" ] && [ ! -e "$HOME/pwned-signed" ]
}

@test "odd folder names and worktrees do not disturb the project list" {
  command -v fd >/dev/null || skip "fd is missing"
  git init -q "$HOME/Projects/good"
  git -C "$HOME/Projects/good" -c user.name=a -c user.email=a@b commit -q --allow-empty -m one
  git -C "$HOME/Projects/good" worktree add -q -b topic "$HOME/Projects/tree"
  mkdir -p "$HOME/Projects/"$'new\nline/.git' "$HOME/Projects/"$'tab\tx/.git' "$HOME/Projects/with space/.git"
  run bash -c 'NOCTRA_HOME=$ROOT; for l in env i18n ui project; do . "$ROOT/lib/$l.sh"; done; set -euo pipefail; _project_items'
  [ "$status" -eq 0 ] && [ "${#lines[@]}" -eq 3 ]
  [[ $output == *"/tree"*topic* && $output == *"/with space"* ]]
}

@test "an alias md from elsewhere does not break the shell" {
  noctra install --config-only
  run zsh -d -f -ic "alias md='mkdir -p' y=ls; source \$ROOT/config/zsh/init.zsh; whence -w md y mkcd" </dev/null
  [[ $output == *"md: function"*"y: function"*"mkcd: function"* ]]
}

@test "the guide has the same topics in every language" {
  topics() { sed -n 's/^## \([a-z]*\) · .*/\1/p' "$1"; }
  for file in "$ROOT"/locales/*.sh; do
    lang=$(basename "$file" .sh)
    [ -n "$(topics "$ROOT/guide/$lang.md")" ]
    [ "$(topics "$ROOT/guide/$lang.md")" = "$(topics "$ROOT/guide/en.md")" ]
  done
  run noctra help ai
  [ "$status" -eq 0 ] && [[ $output == '## AI agent'* && $output != *Lazygit* ]]
  run noctra help nonsense
  [ "$status" -eq 2 ] && [[ $output == *trouble* ]]
}
