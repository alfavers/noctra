load helper

# A computer with a desktop that writes down what it is told.
desktop() {
  mkdir -p "$HOME/bin"
  printf '#!/bin/sh\nprintf "%%s|" "$@" >>"$HOME/sent"\necho >>"$HOME/sent"\n' | tee "$HOME/bin/notify-send" >"$HOME/bin/osascript"
  chmod +x "$HOME"/bin/*
  export PATH=$HOME/bin:$PATH
  unset SSH_CONNECTION TMUX WT_SESSION
  noctra install --config-only
}

@test "notifications: on, off, seconds and nonsense" {
  noctra notify | grep -q '20 s'
  noctra notify 45 | grep -q '45 s'
  noctra notify off
  noctra notify | grep -q 'are off'
  noctra notify toggle | grep -q '45 s'
  for wrong in 4 0 99999 -5 1x maybe '5 6'; do
    run noctra notify $wrong
    [ "$status" -eq 2 ]
  done
  [ "$(noctra notify 0060 | grep -c '60 s')" = 1 ]
  grep -qx notify_after=60 "$HOME/.config/noctra/settings.conf"
}

@test "a notification goes to the desktop, over SSH to the terminal" {
  desktop
  export NOCTRA_TTY=$HOME/tty TERM=xterm-256color
  noctra _notify away 0 135 'just test'
  grep -q '✓ just test|.*2:15 min' "$HOME/sent"
  noctra _notify away 2 3700 ''
  grep -q '✗ Command|.*1:01 h, exit code 2' "$HOME/sent"
  [ ! -e "$HOME/tty" ]
  : >"$HOME/sent"
  SSH_CONNECTION='1 2 3 4' noctra _notify away 0 30 make
  grep -q $'\e]9;✓ make – Finished after 30 s\a' "$HOME/tty"
  SSH_CONNECTION='1 2 3 4' TERM=xterm-kitty noctra _notify kitty 0 30 make
  grep -q $'\e]99;i=noctra:d=1:p=body:o=unfocused;Finished after 30 s\e' "$HOME/tty"
  SSH_CONNECTION='1 2 3 4' TERM=foot noctra _notify away 0 30 make
  grep -q $'\e]777;notify;✓ make;Finished after 30 s\e' "$HOME/tty"
  [ ! -s "$HOME/sent" ]
}

@test "which commands are worth a notification, and what it may say" {
  noctra install --config-only
  # Without a list of the user, and without a word of complaint.
  run zsh -d -ic '_noctra_notify_talks "vim x" && ! _noctra_notify_talks "make" && print fine' </dev/null
  [ "$output" = fine ]
  zsh -d -ic '
    for line in "vim x" "sudo -E vim x" "git log | less" "EDITOR=x man ls" python3 "ssh host" "cd x && htop" "noctra dash" "noctra" "mine 5" "sudo -u me vim x" "while true; do vim x; done" "docker exec -it web sh"; do
      NOCTRA_QUIET=(mine)
      _noctra_notify_talks $line || { print "talks: $line"; exit 1 }
    done
    for line in "make" "python3 train.py" "noctra run test" "A=1 sudo dnf upgrade" "cargo build && ./run" "git clone x" "sudo -u me make" "docker build -t x ."; do
      ! _noctra_notify_talks $line || { print "silent: $line"; exit 1 }
    done
    check() { _noctra_notify_words $1; [[ "$reply" == $2 ]] || { print "$1: $reply"; exit 1 } }
    check "TOKEN=abc sudo just test --key x" "just test"
    check "curl -H secret https://x" curl
    check "/usr/local/bin/backup /home/me" backup
    check "mysqldump customers" mysqldump
    check "git push origin main" "git push"
    check " make secret" ""
    check "npm run build" "npm run"
    check "\$(cat x) y" ""
  ' </dev/null
}

@test "a real shell asks its terminal and tells only what nobody sees" {
  desktop
  noctra notify 5
  # The clock of the shell runs faster, so the test does not have to wait.
  printf 'work() { (( _noctra_began -= 30 )); return $1 }\n' >"$HOME/.config/noctra/local.zsh"
  cat >"$HOME/talk.py" <<'EOF'
import os, pty, select, sys, time
answer = {"away": b"\x1b[O", "here": b"\x1b[I", "silent": b""}[sys.argv[1]]
pid, fd = pty.fork()
if not pid:
    os.environ.update(TERM="xterm-256color", NOCTRA_WELCOME="0")
    os.execvp("zsh", ["zsh", "-d", "-i"])
seen, asked, end, sent = b"", 0, time.time() + 20, 0
while time.time() < end:
    if select.select([fd], [], [], 0.1)[0]:
        try:
            seen += os.read(fd, 65536)
        except OSError:
            break
    elif not sent:
        sent = time.time()
        os.write(fd, sys.argv[2].encode() + b"\r")
    if seen.count(b"\x1b[?1004h") > asked:
        asked += 1
        os.write(fd, answer)
    if sent and time.time() - sent > 2.5:
        os.write(fd, b"exit\r")
        sent = time.time() + 99
open(os.environ['HOME'] + '/seen', 'wb').write(seen)
print(asked, seen.count(b"\x1b[?1004l") >= asked)
EOF
  run python3 "$HOME/talk.py" away 'work 0'
  [ "$output" = '1 True' ]
  for _ in $(seq 30); do [ -s "$HOME/sent" ] && break || sleep 0.1; done
  grep -q '✓ work|' "$HOME/sent"
  ! grep -a '_noctra' "$HOME/seen"
  : >"$HOME/sent"
  # Typed in advance: the next program must not get the answer of the terminal.
  run python3 "$HOME/talk.py" away $'work 0; sleep 1\rhead -c 3 | od -c'
  [ "$output" = '0 True' ]
  run python3 "$HOME/talk.py" here 'work 0'
  [ "$output" = '1 True' ]
  run python3 "$HOME/talk.py" away 'work 130'
  [ "$output" = '0 True' ]
  run python3 "$HOME/talk.py" away true
  [ "$output" = '0 True' ]
  sleep 0.5
  [ ! -s "$HOME/sent" ]
  run python3 "$HOME/talk.py" silent 'work 3'
  for _ in $(seq 30); do [ -s "$HOME/sent" ] && break || sleep 0.1; done
  grep -q '✗ work|.*exit code 3' "$HOME/sent"
}

@test "tmux knows whether the window is in sight" {
  command -v tmux >/dev/null || skip "needs tmux"
  desktop
  tmux -L note -f /dev/null new-session -d -s n -x 80 -y 20 "sh -c '$ROOT/bin/noctra _notify tmux 0 30 make; sleep 30'"
  # Nobody is attached, so nobody sees it.
  for _ in $(seq 50); do [ -s "$HOME/sent" ] && break || sleep 0.1; done
  tmux -L note kill-server
  grep -q '✓ make|' "$HOME/sent"
}

@test "over SSH a tmux window behind another one reaches the terminal too" {
  command -v tmux >/dev/null || skip "needs tmux"
  desktop
  cat >"$HOME/client.py" <<'EOF'
import os, pty, select, subprocess, time
tmux = ["tmux", "-L", "far", "-f", "/dev/null"]
pid, fd = pty.fork()
if not pid:
    os.environ.update(TERM="xterm-256color", SSH_CONNECTION="1 2 3 4")
    os.execvp("tmux", [*tmux, "new-session", "-s", "n"])
seen, end, sent = b"", time.time() + 12, False
while time.time() < end and b"]9;" not in seen:
    if select.select([fd], [], [], 0.2)[0]:
        seen += os.read(fd, 65536)
    elif not sent:
        sent = True
        subprocess.run([*tmux, "new-window", "-d", "-t", "n", f"{os.environ['ROOT']}/bin/noctra _notify tmux 0 30 make"])
subprocess.run([*tmux, "kill-server"])
print("arrived" if "\x1b]9;✓ make – Finished after 30 s\a".encode() in seen else seen[-300:])
EOF
  run python3 "$HOME/client.py"
  [ "$output" = arrived ]
  [ ! -s "$HOME/sent" ]
  # kitty must show it although it is in front itself.
  sed -e 's/xterm-256color/xterm-kitty/' -e 's/b"\]9;" not in/b"30 s" not in/' -e 's/^print.*/print("arrived" if b"o=always" in seen and b"o=unfocused" not in seen else seen[-300:])/' \
    "$HOME/client.py" >"$HOME/kitty.py"
  infocmp xterm-256color | sed 's/^xterm-256color|/xterm-kitty|/' | tic -x -o "$HOME/.terminfo" - 2>/dev/null
  run python3 "$HOME/kitty.py"
  echo "$output"
  [ "$output" = arrived ]
}
