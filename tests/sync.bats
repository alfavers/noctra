load helper

# Two computers are two home folders, the repository is a bare one between them.
setup_file() { age --version >/dev/null 2>&1 || skip "age is missing"; }

on() { # computer command...
  local home=$HOME/$1
  shift
  mkdir -p "$home/.config/noctra"
  (cd "$home" && HOME=$home "$@")
}

two_computers() {
  git init -q --bare "$HOME/repo.git"
  on a "$ROOT/bin/noctra" theme aurora
  on a "$ROOT/bin/noctra" lang fr
  echo 'alias mine=ls # geheim' >"$HOME/a/.config/noctra/local.zsh"
  on a "$ROOT/bin/noctra" sync setup "$HOME/repo.git"
  on b "$ROOT/bin/noctra" theme dawn
  echo 'old' >"$HOME/b/.config/noctra/local.zsh"
  on a "$ROOT/bin/noctra" sync key >"$HOME/key"
  on b "$ROOT/bin/noctra" sync setup "$HOME/repo.git" <"$HOME/key"
}

@test "sync: the second computer gets the settings, the old ones are backed up" {
  two_computers
  diff "$HOME/a/.config/noctra/local.zsh" "$HOME/b/.config/noctra/local.zsh"
  grep -qx theme=aurora "$HOME/b/.config/noctra/settings.conf"
  grep -qx lang=fr "$HOME/b/.config/noctra/settings.conf"
  grep -rqx old "$HOME/b/.local/state/noctra/backups"
  grep -rqx theme=dawn "$HOME/b/.local/state/noctra/backups"
  grep -q '#' "$HOME/b/.cache/noctra/theme/kitty.conf"
}

@test "sync: the repository shows nothing readable and only one file, the key is private" {
  two_computers
  git clone -q -b main "$HOME/repo.git" "$HOME/look"
  [ "$(git -C "$HOME/look" ls-files)" = noctra.age ]
  ! grep -raq 'geheim\|aurora\|AGE-SECRET' "$HOME/look"
  [ "$(git -C "$HOME/look" log --format=%ae%an | sort -u)" = noctra@localhostNoctra ]
  [ "$(cd "$HOME/b/.config/noctra" && find sync.key -perm 600)" = sync.key ]
}

@test "sync: changes go both ways and a second run changes nothing" {
  two_computers
  echo 'alias b=1' >>"$HOME/b/.config/noctra/local.zsh"
  on b "$ROOT/bin/noctra" sync
  on a "$ROOT/bin/noctra" theme ember
  on a "$ROOT/bin/noctra" sync
  on b "$ROOT/bin/noctra" sync
  grep -q 'alias b=1' "$HOME/a/.config/noctra/local.zsh"
  grep -qx theme=ember "$HOME/b/.config/noctra/settings.conf"
  before=$(git -C "$HOME/repo.git" rev-parse main)
  on a "$ROOT/bin/noctra" sync
  on b "$ROOT/bin/noctra" sync
  [ "$before" = "$(git -C "$HOME/repo.git" rev-parse main)" ]
}

@test "sync: a conflict changes nothing without an answer and keeps both versions with one" {
  two_computers
  echo 'from a' >"$HOME/a/.config/noctra/local.zsh"
  echo 'from b' >"$HOME/b/.config/noctra/local.zsh"
  on b "$ROOT/bin/noctra" theme velvet
  on a "$ROOT/bin/noctra" sync
  before=$(git -C "$HOME/repo.git" rev-parse main)
  NOCTRA_YES=0 run on b "$ROOT/bin/noctra" sync </dev/null
  [ "$status" -ne 0 ]
  grep -qx 'from b' "$HOME/b/.config/noctra/local.zsh"
  [ "$before" = "$(git -C "$HOME/repo.git" rev-parse main)" ]
  on b "$ROOT/bin/noctra" sync
  grep -qx 'from a' "$HOME/b/.config/noctra/local.zsh"
  grep -rqx 'from b' "$HOME/b/.local/state/noctra/backups"
  on a "$ROOT/bin/noctra" sync
  grep -qx theme=velvet "$HOME/a/.config/noctra/settings.conf"
}

@test "sync: more files, but no private keys and nothing outside of the home folder" {
  two_computers
  mkdir -p "$HOME/a/.ssh" "$HOME/a/.config/my app/sub" "$HOME/a/.aws"
  echo host >"$HOME/a/.ssh/config"
  echo private >"$HOME/a/.ssh/id_ed25519"
  echo one >"$HOME/a/.config/my app/sub/ä file"
  chmod 700 "$HOME/a/.config/my app/sub/ä file"
  on a "$ROOT/bin/noctra" sync add .ssh ".config/my app"
  for file in /etc/passwd .ssh/id_ed25519 .aws .config/noctra/sync.key missing ..; do
    run on a "$ROOT/bin/noctra" sync add "$file"
    [ "$status" -eq 2 ]
  done
  on a "$ROOT/bin/noctra" sync
  on b "$ROOT/bin/noctra" sync
  grep -qx one "$HOME/b/.config/my app/sub/ä file" && [ -x "$HOME/b/.config/my app/sub/ä file" ]
  grep -qx host "$HOME/b/.ssh/config"
  [ ! -e "$HOME/b/.ssh/id_ed25519" ]
  # Taking a file off the list deletes it nowhere.
  on b "$ROOT/bin/noctra" sync remove .ssh
  on b "$ROOT/bin/noctra" sync
  on a "$ROOT/bin/noctra" sync
  [ -e "$HOME/a/.ssh/config" ] && [ -e "$HOME/b/.ssh/config" ]
  ! grep -q ssh "$HOME/a/.config/noctra/sync.list"
}

@test "sync: a wrong key, foreign data and an old state are refused" {
  two_computers
  age-keygen 2>/dev/null >"$HOME/other"
  run on c "$ROOT/bin/noctra" sync setup "$HOME/repo.git" <"$HOME/other"
  [ "$status" -ne 0 ] && [ ! -e "$HOME/c/.config/noctra/sync.key" ]
  old=$(git -C "$HOME/repo.git" rev-parse main)
  git clone -q -b main "$HOME/repo.git" "$HOME/evil"
  cp "$HOME/evil/noctra.age" "$HOME/old.age"
  push() { git -C "$HOME/evil" -c user.name=x -c user.email=x@x commit -qam x && git -C "$HOME/evil" push -qf origin main; }
  # Somebody who knows the public half can encrypt, but not prove to have the key.
  mkdir -p "$HOME/fake/noctra" "$HOME/fake/settings" "$HOME/fake/home"
  echo 'touch /tmp/pwned' >"$HOME/fake/noctra/local.zsh"
  { echo 'noctra-sync 1 0000 9' && tar -cf - -C "$HOME/fake" settings noctra home; } |
    age -r "$(age-keygen -y "$HOME/key")" >"$HOME/evil/noctra.age"
  push
  run on a "$ROOT/bin/noctra" sync
  [ "$status" -ne 0 ]
  grep -q geheim "$HOME/a/.config/noctra/local.zsh"
  git -C "$HOME/evil" reset -q --hard "$old" && git -C "$HOME/evil" push -qf origin main
  on a "$ROOT/bin/noctra" theme night
  on a "$ROOT/bin/noctra" sync
  git -C "$HOME/evil" pull -q && cp "$HOME/old.age" "$HOME/evil/noctra.age"
  push
  run on a "$ROOT/bin/noctra" sync
  [ "$status" -ne 0 ]
  grep -qx theme=night "$HOME/a/.config/noctra/settings.conf"
}

@test "sync: a repository with other content and a missing one are left alone" {
  git init -q --bare "$HOME/repo.git"
  git clone -q "$HOME/repo.git" "$HOME/work" 2>/dev/null
  git -C "$HOME/work" symbolic-ref HEAD refs/heads/main
  echo x >"$HOME/work/README.md"
  git -C "$HOME/work" add -A
  git -C "$HOME/work" -c user.name=x -c user.email=x@x commit -qm x
  git -C "$HOME/work" push -q origin HEAD:main
  before=$(git -C "$HOME/repo.git" rev-parse main)
  run on a "$ROOT/bin/noctra" sync setup "$HOME/repo.git"
  [ "$status" -ne 0 ] && [ "$before" = "$(git -C "$HOME/repo.git" rev-parse main)" ]
  run on a "$ROOT/bin/noctra" sync setup "$HOME/nowhere.git"
  [ "$status" -ne 0 ]
  run on a "$ROOT/bin/noctra" sync setup 'ext::sh -c "touch pwned"'
  [ "$status" -eq 2 ]
  [ ! -e "$HOME/a/.local/state/noctra/sync/repo" ]
}

@test "sync: values of a newer version stay in the repository and change nothing here" {
  two_computers
  mkdir "$HOME/newer" && cp -R "$ROOT/bin" "$ROOT/lib" "$ROOT/themes" "$ROOT/locales" "$ROOT/config" "$HOME/newer/"
  cp "$ROOT/themes/night.sh" "$HOME/newer/themes/future.sh"
  on a "$HOME/newer/bin/noctra" theme future
  on a "$HOME/newer/bin/noctra" sync
  on b "$ROOT/bin/noctra" sync
  echo more >>"$HOME/b/.config/noctra/local.zsh"
  on b "$ROOT/bin/noctra" sync
  grep -qx theme=aurora "$HOME/b/.config/noctra/settings.conf"
  on a "$HOME/newer/bin/noctra" sync
  grep -qx theme=future "$HOME/a/.config/noctra/settings.conf"
}

@test "sync: the repository named in the environment is not touched, the name of the user stays out" {
  two_computers
  git init -q "$HOME/project"
  echo work >"$HOME/project/file"
  git -C "$HOME/project" add file
  echo 'alias c=1' >>"$HOME/a/.config/noctra/local.zsh"
  export GIT_DIR=$HOME/project/.git GIT_WORK_TREE=$HOME/project GIT_INDEX_FILE=$HOME/project/.git/index
  GIT_AUTHOR_NAME=Me GIT_AUTHOR_EMAIL=me@real GIT_COMMITTER_EMAIL=me@real on a "$ROOT/bin/noctra" sync
  unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE
  [ "$(cat "$HOME/project/file")" = work ]
  [ "$(git -C "$HOME/project" status --porcelain)" = 'A  file' ]
  ! git -C "$HOME/project" remote | grep -q .
  [ "$(git -C "$HOME/repo.git" log --format=%ae%ce main | sort -u)" = noctra@localhostnoctra@localhost ]
}

@test "sync: links and renamed keys do not get private files in" {
  two_computers
  mv "$HOME/a/.config" "$HOME/a/dot" && ln -s dot "$HOME/a/.config"
  mkdir -p "$HOME/a/dot/noctra/memory" "$HOME/a/.ssh" "$HOME/a/.gnupg" "$HOME/a/mix"
  echo note >"$HOME/a/dot/noctra/memory/x"
  # In two parts, so that nobody and no scanner takes this for a real one.
  printf -- '-----BEGIN OPENSSH %s-----\nx\n' 'PRIVATE KEY' >"$HOME/a/.ssh/github"
  echo pass >"$HOME/a/.ssh/id_x"
  echo pass >"$HOME/a/.gnupg/key"
  ln -s ../.ssh/id_x "$HOME/a/mix/harmless"
  ln -s .gnupg "$HOME/a/other"
  echo '{}' >"$HOME/a/mix/.Credentials.json"
  echo good >"$HOME/a/mix/good"
  on a "$ROOT/bin/noctra" sync add .config dot .ssh mix
  run on a "$ROOT/bin/noctra" sync add mix/harmless
  [ "$status" -eq 2 ]
  run on a "$ROOT/bin/noctra" sync add other
  [ "$status" -eq 2 ]
  on a "$ROOT/bin/noctra" sync
  git -C "$HOME/repo.git" show main:noctra.age | age -d -i "$HOME/key" | tail -n +2 | tar -tf - | grep -v '/$' | grep home/ >"$HOME/sent"
  grep -qx home/mix/good "$HOME/sent"
  ! grep -iE '/noctra/|ssh|harmless|other|credentials|gnupg' "$HOME/sent"
}

@test "sync: a stopped run leaves nothing readable, a failed upload keeps the theme complete" {
  two_computers
  on a "$ROOT/bin/noctra" theme dawn
  on a "$ROOT/bin/noctra" sync
  echo more >>"$HOME/b/.config/noctra/local.zsh"
  printf '#!/bin/sh\nexit 1\n' >"$HOME/repo.git/hooks/pre-receive"
  chmod +x "$HOME/repo.git/hooks/pre-receive"
  run on b "$ROOT/bin/noctra" sync
  [ "$status" -ne 0 ]
  [ ! -e "$HOME/b/.local/state/noctra/sync/work" ] && [ ! -e "$HOME/b/.local/state/noctra/sync/running" ]
  diff "$HOME/a/.cache/noctra/theme/tmux.conf" "$HOME/b/.cache/noctra/theme/tmux.conf"
  rm "$HOME/repo.git/hooks/pre-receive"
  on b "$ROOT/bin/noctra" sync
  on a "$ROOT/bin/noctra" sync
  grep -qx more "$HOME/a/.config/noctra/local.zsh"
}

@test "sync: without any setting and after a wrong address the second computer still gets in" {
  git init -q --bare "$HOME/repo.git"
  git init -q --bare "$HOME/wrong.git"
  on a "$ROOT/bin/noctra" sync setup "$HOME/repo.git"
  on a "$ROOT/bin/noctra" sync key >"$HOME/key"
  on b "$ROOT/bin/noctra" sync setup "$HOME/wrong.git"
  on b "$ROOT/bin/noctra" sync setup "$HOME/repo.git" <"$HOME/key"
  diff "$HOME/a/.config/noctra/sync.key" "$HOME/b/.config/noctra/sync.key"
  [ -s "$HOME/b/.config/noctra/sync.old.key" ]
}

@test "sync: unusual names stop nothing" {
  two_computers
  mkdir "$HOME/a/odd"
  touch "$HOME/a/odd/line
break" "$HOME/a/odd/#hash" "$HOME/a/-n"
  echo x >"$HOME/a/odd/-dash"
  on a "$ROOT/bin/noctra" sync add odd -n 'odd/#hash'
  on a "$ROOT/bin/noctra" sync
  on b "$ROOT/bin/noctra" sync
  [ -e "$HOME/b/odd/-dash" ] && [ -e "$HOME/b/odd/#hash" ] && [ -e "$HOME/b/-n" ]
}

@test "sync: two runs at once do not disturb each other, a crashed one does not block" {
  two_computers
  for i in 1 2 3 4 5; do
    echo "$i" >"$HOME/a/.config/noctra/local.zsh"
    on a "$ROOT/bin/noctra" sync >"$HOME/one" 2>&1 & one=$!
    on a "$ROOT/bin/noctra" sync >"$HOME/two" 2>&1 & two=$!
    good=0
    if wait "$one"; then good=$((good + 1)); fi
    if wait "$two"; then good=$((good + 1)); fi
    [ "$good" -ge 1 ]
    on b "$ROOT/bin/noctra" sync
    grep -qx "$i" "$HOME/b/.config/noctra/local.zsh"
  done
  # The number of a program that has nothing to do with it.
  mkdir "$HOME/a/.local/state/noctra/sync/running"
  echo 1 >"$HOME/a/.local/state/noctra/sync/running/pid"
  on a "$ROOT/bin/noctra" sync
}

@test "sync: the own state behind a link stays out" {
  two_computers
  mv "$HOME/a/.local" "$HOME/a/loc" && ln -s loc "$HOME/a/.local"
  on a "$ROOT/bin/noctra" sync add loc .local
  on a "$ROOT/bin/noctra" sync
  ! git -C "$HOME/repo.git" show main:noctra.age | age -d -i "$HOME/key" | tail -n +2 | tar -tf - | grep home/.*sync
}

@test "sync: a fixed theme on one computer ends the automatic one on the other" {
  two_computers
  # Both follow the system, and each shows something else. macOS always gives an answer: a is dark there, b is light.
  mkdir "$HOME/fake"
  printf '#!/bin/sh\ncase $HOME/$3 in */a/AppleInterfaceStyle) echo Dark ;; *) exit 1 ;; esac\n' >"$HOME/fake/defaults"
  chmod +x "$HOME/fake/defaults"
  PATH=$HOME/fake:$PATH
  for computer in a b; do printf 'theme_auto=on\ntheme_dark=aurora\n' >>"$HOME/$computer/.config/noctra/settings.conf"; done
  sed -i.bak 's/^theme=.*/theme=dawn/' "$HOME/b/.config/noctra/settings.conf"
  on a "$ROOT/bin/noctra" sync
  on b "$ROOT/bin/noctra" sync
  grep -qx theme=aurora "$HOME/a/.config/noctra/settings.conf"
  grep -qx theme=dawn "$HOME/b/.config/noctra/settings.conf"
  on a "$ROOT/bin/noctra" theme ember
  on a "$ROOT/bin/noctra" sync
  on b "$ROOT/bin/noctra" sync
  on a "$ROOT/bin/noctra" sync
  for computer in a b; do
    grep -qx theme=ember "$HOME/$computer/.config/noctra/settings.conf"
    grep -qx theme_auto=off "$HOME/$computer/.config/noctra/settings.conf"
  done
}

@test "sync: a theme of the user travels, a file that is none does not" {
  two_computers
  on a "$ROOT/bin/noctra" theme new sea --background '#0a1a20' --accent '#ff9966'
  echo 'touch bad' >"$HOME/a/.config/noctra/themes/none.theme"
  on a "$ROOT/bin/noctra" sync
  on b "$ROOT/bin/noctra" sync
  grep -qx theme=sea "$HOME/b/.config/noctra/settings.conf"
  diff "$HOME/a/.config/noctra/themes/sea.theme" "$HOME/b/.config/noctra/themes/sea.theme"
  [ ! -e "$HOME/b/.config/noctra/themes/none.theme" ]
  grep -q '^background #0a1a20$' "$HOME/b/.cache/noctra/theme/kitty.conf"
  # A file that is no theme is not sent, neither directly nor through a link. Once corrected, it travels.
  echo 'secret' >"$HOME/a/note"
  ln -s "$HOME/a/note" "$HOME/a/.config/noctra/themes/leak.theme"
  on a "$ROOT/bin/noctra" sync
  on b "$ROOT/bin/noctra" sync
  [ ! -e "$HOME/b/.config/noctra/themes/leak.theme" ]
  echo 'BG=#101010 # mine' >"$HOME/a/.config/noctra/themes/none.theme"
  on a "$ROOT/bin/noctra" sync
  on b "$ROOT/bin/noctra" sync
  [ -f "$HOME/b/.config/noctra/themes/none.theme" ]
  # A mistake is not overwritten with the old version, and a name that Noctra uses does not come back each time.
  echo 'BG=#12' >"$HOME/a/.config/noctra/themes/none.theme"
  on a "$ROOT/bin/noctra" sync
  grep -qx 'BG=#12' "$HOME/a/.config/noctra/themes/none.theme"
  # Once it is corrected, a change made elsewhere in the meantime is not lost without a question.
  echo 'BG=#222222' >"$HOME/b/.config/noctra/themes/none.theme"
  on b "$ROOT/bin/noctra" sync
  on a "$ROOT/bin/noctra" sync
  echo 'BG=#333333' >"$HOME/a/.config/noctra/themes/none.theme"
  NOCTRA_YES=0 run on a "$ROOT/bin/noctra" sync
  [ "$status" -ne 0 ]
  on b "$ROOT/bin/noctra" sync
  grep -qx 'BG=#222222' "$HOME/b/.config/noctra/themes/none.theme"
  on a "$ROOT/bin/noctra" sync
  grep -qx 'BG=#222222' "$HOME/a/.config/noctra/themes/none.theme"
  grep -rqx 'BG=#333333' "$HOME/a/.local/state/noctra/backups"
  cp "$HOME/a/.config/noctra/themes/sea.theme" "$HOME/a/.config/noctra/themes/night.theme"
  on a "$ROOT/bin/noctra" sync
  on b "$ROOT/bin/noctra" sync
  [ ! -e "$HOME/b/.config/noctra/themes/night.theme" ]
}
