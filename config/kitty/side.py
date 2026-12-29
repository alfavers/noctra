"""AI side panel on and off: a kitten without a window of its own, mapped in the generated theme file."""
import os
import shutil
import subprocess

from kittens.tui.handler import result_handler

# user-keys[90] in tmux.conf and side.conf.
TMUX_KEY = b"\x1b[5790;90~"


def main(args):
    pass


def in_tmux(window):
    # Not child.foreground_processes: on Linux kitty overlooks tmux there, because it calls itself "tmux: client".
    try:
        group = os.tcgetpgrp(window.child.child_fd)
        return subprocess.run(["pgrep", "-g", str(group), "-x", "tmux(: client)?"], stdout=subprocess.DEVNULL).returncode == 0
    except OSError:
        return False


def command():
    # Started from the desktop, kitty does not know the PATH of the shell.
    if shutil.which("zsh"):
        return ["zsh", "-ic", "exec noctra _side"]
    return [os.path.expanduser("~/.local/bin/noctra"), "_side"]


@result_handler(no_ui=True)
def handle_result(args, answer, target_window_id, boss):
    window = boss.active_window
    tab = boss.active_tab
    if window is None or tab is None:
        return
    # Any program can set a variable of its window, so the command counts as well.
    panels = [each for each in tab if "noctra_side" in each.user_vars and any("_side" in part for part in each.child.argv)]
    if panels:
        for panel in panels:
            boss.mark_window_for_close(panel)
        return
    if in_tmux(window):
        window.write_to_child(TMUX_KEY)
        return
    # A zoomed window would hide the panel.
    if tab.current_layout.name == "stack" and "splits" in tab.enabled_layouts:
        tab.goto_layout("splits")
    boss.call_remote_control(window, (
        "launch", "--location=vsplit", "--bias=38", "--cwd=current", "--var=noctra_side=1", "--env=NOCTRA_WELCOME=0", *command()))
    # The split only divides the active window: beside several windows the panel gets the full height.
    if tab.current_layout.name == "splits":
        tab.layout_action("move_to_screen_edge", ("right",))
        tab.layout_action("bias", ("38",))
