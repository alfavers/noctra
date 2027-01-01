load helper

# "ssh" that runs the command here with another home folder, like sshd does with the login shell.
fake_ssh() {
  mkdir -p "$HOME/fake" "$HOME/server"
  cat >"$HOME/fake/ssh" <<'EOF'
#!/usr/bin/env bash
[ "$1" != -G ] || { [ -z "${FAKE_REMOTE:-}" ] || echo "$FAKE_REMOTE"; exit 0; }
printf '%s\n' "$#" >"$HOME/ssh.count"
printf '%s\n' "${@:1:$#-1}" >"$HOME/ssh.args"
printf '%s' "${*: -1}" >"$HOME/ssh.command"
EOF
  chmod +x "$HOME/fake/ssh"
  export PATH=$HOME/fake:$PATH
}

# Runs a program in a terminal and types into it.
terminal() { # text command...
  python3 - "$@" <<'EOF'
import os, pty, select, sys, time
text, command = sys.argv[1], sys.argv[2:]
pid, fd = pty.fork()
if pid == 0:
    os.execvp(command[0], command)
out, end, sent = b"", time.time() + 20, False
while time.time() < end:
    if select.select([fd], [], [], 0.7)[0]:
        try:
            part = os.read(fd, 65536)
        except OSError:
            break
        if not part:
            break
        out += part
    elif text and not sent:
        os.write(fd, text.encode())
        sent = True
sys.stdout.write(out.decode(errors="replace"))
EOF
}

server() { # shell text
  (
    command=$(cat "$HOME/ssh.command")
    export HOME=$HOME/server SHELL=$1 TERM=xterm-kitty SSH_CONNECTION=x
    unset NOCTRA_YES
    cd "$HOME" && terminal "$2" "$SHELL" -c "$command"
  )
}

@test "ssh: the options and the server are passed on, nothing private is sent" {
  fake_ssh
  mkdir -p "$HOME/.config/noctra"
  echo 'export TOKEN=geheim' >"$HOME/.config/noctra/local.zsh"
  terminal '' "$ROOT/bin/noctra" ssh -p 2222 me@web1
  diff <(printf '%s\n' -t -p 2222 me@web1) "$HOME/ssh.args"
  # Dropbear refuses longer commands.
  [ "$(wc -c <"$HOME/ssh.command")" -lt 9000 ]
  code=$(sed 's/.*b=\([A-Za-z0-9+/=]*\);.*/\1/' "$HOME/ssh.command" | base64 -d | gzip -dc)
  [[ $code == *_nc_prompt* ]]
  [[ $code != *geheim* ]]
}

@test "ssh: commands, tunnels and own remote commands stay with ssh" {
  fake_ssh
  for args in "web1 uptime" "-N web1" "-L 1:a:2 -Nf web1" "-V" "-O exit web1" "web1 -- ls" "-- web1 -p 22"; do
    # shellcheck disable=SC2086
    terminal '' "$ROOT/bin/noctra" ssh $args
    # shellcheck disable=SC2086
    set -- $args
    [ "$(cat "$HOME/ssh.count")" = $# ]
  done
  for value in "remotecommand htop" "requesttty no" "requesttty false" "sessiontype none" "stdinnull yes"; do
    FAKE_REMOTE=$value terminal '' "$ROOT/bin/noctra" ssh web1
    [ "$(cat "$HOME/ssh.count")" = 1 ]
  done
  FAKE_REMOTE='requesttty auto' terminal '' "$ROOT/bin/noctra" ssh web1
  [ "$(cat "$HOME/ssh.count")" = 3 ]
  for args in "web1 -p 22" "-4Cp 22 web1" "-p22 web1" "-- web1"; do
    # shellcheck disable=SC2086
    terminal '' "$ROOT/bin/noctra" ssh $args
    grep -q noctra-lean "$HOME/ssh.command" || grep -q base64 "$HOME/ssh.command"
  done
}

@test "ssh: bash and zsh on the server get the prompt, their own files are loaded and unchanged" {
  fake_ssh
  terminal '' "$ROOT/bin/noctra" ssh web1
  echo 'export FROM_PROFILE=yes; PROMPT_COMMAND="FROM_COMMAND=yes;"' >"$HOME/server/.bash_profile"
  echo 'export FROM_ENV=yes' >"$HOME/server/.zshenv"
  echo 'FROM_RC=yes' >"$HOME/server/.zshrc"
  before=$(cd "$HOME/server" && cksum .bash_profile .zshenv .zshrc)
  text='umask; echo "<$FROM_PROFILE$FROM_COMMAND$FROM_ENV$FROM_RC|$TERM|${ZDOTDIR:-none}>"; alias gs
false
exit
'
  run server "$(command -v bash)" "$text"
  [[ $output == *'<yesyes|xterm-'*'|none>'* && $output == *'╭─'* && $output == *'git status -sb'* ]]
  [[ $output != *$'\n0077'* ]]
  run server "$(command -v zsh)" "$text"
  [[ $output == *'<yesyes|xterm-'*'|none>'* && $output == *'╭─'* && $output == *'git status -sb'* ]]
  [ "$before" = "$(cd "$HOME/server" && cksum .bash_profile .zshenv .zshrc)" ]
  # All that is new.
  [ "$(cd "$HOME/server" && find . -path ./.cache -prune -o -type f -print | grep -vE 'zshrc|zshenv|bash_profile|_history|zcompdump')" = "" ]
}

@test "ssh: aliases, history and strict settings of the server survive" {
  fake_ssh
  terminal '' "$ROOT/bin/noctra" ssh web1
  seq 1 30000 >"$HOME/server/.bash_history"
  cat >"$HOME/server/.bash_profile" <<'EOF'
HISTFILESIZE=-1 HISTSIZE=50000
alias tmux='tmux -2' vim=nvim gs='echo mine'
g() { echo mine; }
set -u
seen() { echo "saw $?"; }
PROMPT_COMMAND=seen
EOF
  cat >"$HOME/server/.zshrc" <<'EOF'
alias tmux='tmux -2' vim=nvim gs='echo mine'
g() { echo mine; }
setopt nounset
HISTSIZE=50000 SAVEHIST=0
EOF
  text='(exit 7)
gs; g; echo "<$HISTSIZE ${SAVEHIST:-none}>"; alias vim
exit
'
  run server "$(command -v bash)" "$text"
  [[ $output == *'╭─'* && $output == *'saw 7'* && $output == *'<50000 none>'* && $output == *"vim='nvim'"* ]]
  [[ $output != *'not found'* && $output != *unbound* && $output != *syntax* ]]
  [ "$(grep -c mine <<<"$output")" -ge 2 ]
  [ "$(wc -l <"$HOME/server/.bash_history")" -ge 30000 ]
  run server "$(command -v zsh)" "$text"
  [[ $output == *'╭─'* && $output == *'<50000 0>'* && $output == *'vim=nvim'* ]]
  [[ $output != *'not found'* && $output != *'parameter not set'* && $output != *'parse error'* ]]
}

@test "ssh: the name of a branch is never run" {
  fake_ssh
  terminal '' "$ROOT/bin/noctra" ssh web1
  git init -q "$HOME/server/repo"
  git -C "$HOME/server/repo" symbolic-ref HEAD 'refs/heads/$(touch${IFS}pwned)`touch${IFS}pwned`%n'
  for shell in bash zsh; do
    run server "$(command -v $shell)" $'cd repo\necho done\nexit\n'
    [[ $output == *'$(touch${IFS}pwned)`touch${IFS}pwned`%n'* ]]
    [ ! -e "$HOME/server/repo/pwned" ] && [ ! -e "$HOME/server/pwned" ]
  done
}

@test "ssh: the servers come from the configuration and its included files" {
  mkdir -p "$HOME/.ssh/conf.d"
  printf 'Include conf.d/* missing/*\nHost web1 web2\n  User me\nHost *.intern !bad *\nhost "db"\n' >"$HOME/.ssh/config"
  printf 'Host extra\n' >"$HOME/.ssh/conf.d/a"
  [ "$(noctra _hosts | sort | tr '\n' ' ')" = "db extra web1 web2 " ]
}

@test "container: the user and the folder of a dev container are used" {
  mkdir "$HOME/fake"
  cat >"$HOME/fake/podman" <<'EOF'
#!/bin/sh
case "$1 $*" in
  ps*) printf 'podman\tapp\timage:1\n' ;;
  *metadata*) echo '[{"id":"x"},{"remoteUser":"node"}]' ;;
  *local_folder*) echo /home/me/shop ;;
  exec*) printf '%s\n' "$@" >"$HOME/podman.args" ;;
esac
EOF
  chmod +x "$HOME/fake/podman"
  PATH=$HOME/fake:$PATH noctra container app </dev/null
  grep -qx node "$HOME/podman.args"
  grep -qx NOCTRA_DIR=/workspaces/shop "$HOME/podman.args"
  PATH=$HOME/fake:$PATH run noctra container other
  [ "$status" -eq 2 ]
}

@test "install --lean writes two blocks, downloads nothing and can be removed" {
  printf 'mine\n' >"$HOME/.bashrc"
  noctra install --yes --lean --theme dawn
  [ -s "$HOME/.cache/noctra-lean/bashrc" ] && [ -s "$HOME/.cache/noctra-lean/colours" ]
  [ ! -e "$HOME/.local/bin/noctra" ]
  grep -q noctra-lean "$HOME/.bashrc" && grep -q noctra-lean "$HOME/.zshrc"
  noctra uninstall --yes
  [ "$(cat "$HOME/.bashrc")" = mine ]
  [ ! -e "$HOME/.cache/noctra-lean" ] && [ ! -e "$HOME/.zshrc" ]
}

# "ssh" that answers like a server, for commands that do not open a shell.
plain_ssh() {
  mkdir -p "$HOME/fake"
  cat >"$HOME/fake/ssh" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$*" >>"$HOME/ssh.log"
case " $* " in
  *" -O exit "*) exit 0 ;;
  *" down "*) echo refused >&2; exit 255 ;;
  *" slow "*) sleep 0.5 ;;
  *" sh ") cat >"$HOME/ssh.script"; cat "$HOME/answer"; exit ;;
esac
sh -c "${*: -1}"
EOF
  chmod +x "$HOME/fake/ssh"
  export PATH=$HOME/fake:$PATH
}

@test "ssh --run: all servers, in the given order, and a failure shows" {
  plain_ssh
  run noctra ssh --run 'echo one; exit 0' slow web2 down
  [ "$status" -eq 1 ]
  [ "$(grep -n '●' <<<"$output" | cut -d: -f1 | tr '\n' ' ')" = "1 3 5 " ]
  [[ ${lines[0]} == *slow* && ${lines[1]} == '  one' && ${lines[4]} == *down*255* && ${lines[5]} == *refused* ]]
  grep -q 'BatchMode=yes' "$HOME/ssh.log"
  run noctra ssh --run true web1 web2
  [ "$status" -eq 0 ]
  rm "$HOME/ssh.log"
  for name in -oProxyCommand=x '' 'a b'; do
    run noctra ssh --run true "$name"
    [ "$status" -eq 2 ]
    run noctra ssh --tiles web1 "$name"
    [ "$status" -eq 2 ]
  done
  run noctra ssh --run
  [ "$status" -eq 2 ]
  [ ! -e "$HOME/ssh.log" ]
}

@test "ssh --look: only harmless names of the server are offered" {
  plain_ssh
  cat >"$HOME/answer" <<'EOF'
load 0.50 8
memory 2048 8192
disk 42
up 90061
tmux 2 main two
tmux 1 x'; touch pwned; '
tmux 1 -d
tmux x y
screen - 12.build
podman docker.io/postgres:17 db
docker img $(touch)
load 1;2 3
end
EOF
  printf 'podman img \033[31mred\n' >>"$HOME/answer"
  run noctra ssh --look web1
  [ "$status" -eq 1 ]
  sed -i.old '$d' "$HOME/answer"
  run noctra ssh --look web1
  [ "$status" -eq 0 ]
  [[ ${lines[0]} == *'0.50 / 8'*'2.0 / 8.0 GB'*'42 %'*'1 d 1 h'* ]]
  [ "$(printf '%s\n' "${lines[@]:1}")" = $'tmux main two\nscreen 12.build\npodman db' ]
  # Nothing is left of the shared connection.
  path=$(grep -o 'ControlPath=[^ ]*' "$HOME/ssh.log" | head -n 1)
  [ ! -e "$(dirname "${path#*=}")" ]
  # What is asked there runs with any sh, and ends with the word that proves it.
  [ "$(sh "$HOME/ssh.script" 2>/dev/null | tail -n 1)" = end ]
}

@test "ssh --tiles: one pane for each server, and typing into all is off at first" {
  command -v tmux >/dev/null || skip "tmux is missing"
  plain_ssh
  export TMUX_TMPDIR=$(mktemp -d /tmp/nt.XXXXXX)
  tmux -f "$ROOT/config/tmux/tmux.conf" new-session -d -x 120 -y 40 cat
  TMUX=$(tmux display-message -p '#{socket_path},1,0') noctra ssh --tiles down down || true
  sleep 0.5
  panes=$(tmux list-panes -s -F '#{@noctra_server} #{pane_synchronized}' | sort | tr '\n' ',')
  tmux kill-server
  rm -rf "$TMUX_TMPDIR"
  [[ $panes == *'down 0,down 0,'* ]]
}

@test "the ssh configuration of the user stays valid" {
  # The first value wins in ssh, so an IgnoreUnknown of ours would switch off theirs.
  ! grep -q 'o IgnoreUnknown' "$ROOT/lib/servers.sh"
}
