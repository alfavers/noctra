# shellcheck shell=bash
# shellcheck disable=SC2153
# Interactive surfaces: banner, main menu and pickers.

_rgb() { printf '%d %d %d' "0x${1:1:2}" "0x${1:3:2}" "0x${1:5:2}"; }

# Colour between two #rrggbb values; position 0-100.
mix() { # from to position
  local r1 g1 b1 r2 g2 b2
  read -r r1 g1 b1 <<<"$(_rgb "$1")"
  read -r r2 g2 b2 <<<"$(_rgb "$2")"
  printf '%d;%d;%d' $((r1 + (r2 - r1) * $3 / 100)) $((g1 + (g2 - g1) * $3 / 100)) $((b1 + (b2 - b1) * $3 / 100))
}

LOGO_COLUMNS=68
logo() {
  local line i=0
  theme_load "$(conf_get theme night)"
  while IFS= read -r line; do
    printf '%s\e[38;2;%sm%s\e[0m\n' "${1:-}" "$(mix "$PINK" "$BLUE" $((i * 20)))" "$line"
    i=$((i + 1))
  done <"$NOCTRA_HOME/config/logo.txt"
}

banner() {
  if [ -z "$C_RESET" ]; then
    printf 'NOCTRA %s\n' "$NOCTRA_VERSION"
    return 0
  fi
  echo
  logo '  '
  printf '  %s%s · %s%s\n' "$C_DIM" "$(t tagline)" "$NOCTRA_VERSION" "$C_RESET"
}

_fzf_theme() {
  theme_load "$1"
  printf 'bg:%s,bg+:%s,fg:%s,fg+:%s,hl:%s,hl+:%s,border:%s,label:%s,header:%s,info:%s,pointer:%s,prompt:%s,gutter:%s,preview-bg:%s,preview-border:%s' \
    "$BG" "$BG_SEL" "$FG_DIM" "$FG" "$ACCENT" "$ACCENT" "$ACCENT" "$ACCENT" "$MUTED" "$MUTED" "$ACCENT" "$ACCENT" "$BG" "$BG" "$BG_SEL"
}

pick() { # label header [fzf options...]; reads "id<TAB>text" lines
  local label=$1 header=$2
  shift 2
  FZF_DEFAULT_OPTS='' fzf --delimiter '\t' --with-nth 2 --accept-nth 1 --layout reverse --height 100% --margin '3%,5%' --padding 1,2 \
    --border rounded --border-label " $label " --header "$header" --prompt '❯ ' --pointer '▌' --info hidden --cycle \
    --color "$(_fzf_theme "$(conf_get theme night)")" "$@"
}

# Colour sample, shown while browsing the themes.
theme_sample() { # name
  local c
  case $1 in
    auto | new)
      printf '\n  %s\n' "$(t "$([ "$1" = new ] && echo theme_card || echo look_card)")"
      return 0
      ;;
  esac
  theme_load "$1"
  local r=$'\e[0m' bg
  _fg() { printf '\e[38;2;%sm' "$(_rgb "$1" | tr ' ' ';')"; }
  _bg() { printf '\e[48;2;%sm' "$(_rgb "$1" | tr ' ' ';')"; }
  bg=$(_bg "$BG")
  printf '\n  %s%s Noctra %s %s\n\n  ' "$(_bg "$ACCENT")" "$(_fg "$BG")" "$1" "$r"
  for c in "$RED" "$ORANGE" "$YELLOW" "$GREEN" "$CYAN" "$BLUE" "$PURPLE" "$PINK"; do printf '%s    %s' "$(_bg "$c")" "$r"; done
  printf '\n\n'
  _row() { printf '  %s %-46s%s\n' "$bg$(_fg "$1")" "$2" "$r"; }
  _row "$MUTED" '// deploy.ts'
  _row "$PURPLE" 'export async function deploy() {'
  _row "$BLUE" '  const app = await build("main");'
  _row "$GREEN" '  log.info("ready in 1.2 s");'
  _row "$ORANGE" '  return app.publish({ retries: 3 });'
  _row "$FG" '}'
  printf '\n  %s%s + added line %s\n  %s%s - removed line %s\n' "$(_bg "$DIFF_ADD")" "$(_fg "$GREEN")" "$r" "$(_bg "$DIFF_DEL")" "$(_fg "$RED")" "$r"
}

# One line per theme with its colours.
_theme_item() ( # name
  local c
  theme_load "$1"
  printf '%s\t' "$1"
  for c in "$PINK" "$PURPLE" "$BLUE" "$CYAN" "$GREEN" "$YELLOW"; do printf '\e[38;2;%sm● ' "$(mix "$c" "$c" 0)"; done
  printf '\e[0m %s\n' "$(printf '%s' "$1" | LC_ALL=C awk '{ print toupper(substr($0, 1, 1)) substr($0, 2) }')"
)

# The running terminal changes its colours while you browse.
theme_pick() {
  local current choice self
  current=$(conf_get theme night)
  self=$(printf '%q' "$NOCTRA_HOME/bin/noctra")
  # The active theme comes first, so opening the list changes nothing.
  choice=$({
    ! look_on || printf 'auto\t◐ %s\n' "$(t look_item)"
    for item in "$current" $(theme_available | grep -vxF -- "$current"); do _theme_item "$item"; done
    look_on || printf 'auto\t◐ %s\n' "$(t look_item)"
    printf 'new\t󰏘 %s\n' "$(t theme_item)"
  } |
    pick "$(t help_theme)" "$(t pick_hint)" --ansi --preview "$self _sample {1}" --preview-window right,60%,border-left \
      --bind "focus:execute-silent($self _apply {1})") || choice=
  if [ "$choice" = new ]; then
    # Browsing may have changed the colours of the window.
    theme_alone theme_refresh
    theme_make new
  elif [ -n "$choice" ]; then
    cmd_theme "$choice"
  else
    theme_alone theme_refresh
  fi
}

lang_name() {
  case $1 in
    de) echo Deutsch ;;
    en) echo English ;;
    es) echo Español ;;
    fr) echo Français ;;
    it) echo Italiano ;;
    pt) echo Português ;;
    tr) echo Türkçe ;;
    *) echo "$1" ;;
  esac
}

lang_pick() {
  local choice code
  choice=$(for code in $(i18n_available); do printf '%s\t%s\n' "$code" "$(lang_name "$code")"; done |
    pick "$(t help_lang)" "$(t pick_hint)") || return 0
  cmd_lang "$choice"
}

stack_pick() {
  local choice stack mark
  choice=$(for stack in $(stack_available); do
    mark=' '
    ! stack_enabled "$stack" || mark='●'
    printf '%s\t%s %s\n' "$stack" "$mark" "$stack"
  done | pick "$(t help_stack)" "$(t pick_multi_hint)" --multi --marker '✓ ' \
    --preview "$(printf '%q' "$NOCTRA_HOME/bin/noctra") _tools {1}") || return 0
  # shellcheck disable=SC2086
  cmd_stack $choice
}

# Short guide: one file per language, one "## id · title" per topic.
_guide_file() {
  local file=$NOCTRA_HOME/guide/$NOCTRA_LANG.md
  [ -f "$file" ] || file=$NOCTRA_HOME/guide/en.md
  printf '%s' "$file"
}

guide_topics() { sed -n 's/^## \([^ ]*\) · \(.*\)/\1	\2/p' "$(_guide_file)"; }

guide_show() { # topic
  local text width=${FZF_PREVIEW_COLUMNS:-$(tput cols 2>/dev/null || echo 80)}
  text=$(awk -v id="$1" '/^## / { on = $2 == id; if (on) sub(/^## [^ ]* · /, "## ") } on' "$(_guide_file)")
  if [ -z "$text" ]; then
    err "$(t guide_unknown "$1" "$(guide_topics | cut -f1 | tr '\n' ' ')")"
    return 2
  fi
  [ "$width" -le 88 ] || width=88
  if has glow && { [ -t 1 ] || [ -n "${FZF_PREVIEW_COLUMNS:-}" ]; }; then
    printf '%s\n' "$text" | CLICOLOR_FORCE=1 glow -s "$THEME_DIR/glow.json" -w "$width" -
  else
    printf '%s\n' "$text"
  fi
}

guide_pick() {
  local self
  if ! has fzf || [ ! -t 0 ] || [ ! -t 1 ]; then
    cat "$(_guide_file)"
    return 0
  fi
  self=$(printf '%q' "$NOCTRA_HOME/bin/noctra")
  # Reading happens in the preview, so Enter has nothing to choose.
  guide_topics | pick "$(t menu_guide)" "$(t guide_hint)" --preview "$self help {1}" --bind enter:ignore \
    --preview-window 'right,72%,border-left,wrap,<60(down,75%,border-top)' >/dev/null || true
}

_hub_items() {
  local cmd icon
  while read -r cmd icon; do
    printf '%s\t\e[35m%s\e[0m  %s\n' "$cmd" "$icon" "$(t "menu_$cmd")"
  done <<EOF
dash 󰕮
project 󰉋
run 󰐊
new 󰝒
db 󰆼
ssh 󰒋
container 󰡨
ai 󱙺
speed 󰛳
guide 󰋖
theme 󰏘
motion 󰑮
backdrop 󰸉
scene 󰖔
gadgets 󰄛
notify 󰂚
lang 󰗊
stack 󰏗
keys 󰌌
doctor 󰓙
bench 󰓅
update 󰚰
sync 󰓦
restore 󰁯
EOF
}

# Right side of the main menu: useful content for the highlighted entry.
hub_card() { # entry
  local item active
  C_RESET=$'\e[0m' C_BOLD=$'\e[1m' C_DIM=$'\e[2m' C_ACCENT=$'\e[35m' C_OK=$'\e[32m'
  printf '\n  %s%s%s\n\n' "$C_BOLD$C_ACCENT" "$(t "help_$1")" "$C_RESET"
  case $1 in
    theme) theme_sample "$(conf_get theme night)" ;;
    motion) printf '  %s\n\n  %s%s%s\n' "$(cmd_motion)" "$C_DIM" "$(t motion_card)" "$C_RESET" ;;
    backdrop) printf '  %s\n\n  %s%s%s\n' "$(_backdrop_report)" "$C_DIM" "$(t backdrop_card)" "$C_RESET" ;;
    dash) if gadgets_python; then FZF_PREVIEW_COLUMNS=${FZF_PREVIEW_COLUMNS:-60} _gadget card; else t gadgets_python; fi ;;
    gadgets) if gadgets_python; then _gadget items | cut -f2 | sed 's/^/  /'; else t gadgets_python; fi ;;
    notify) printf '  %s\n\n  %s%s%s\n' "$(cmd_notify)" "$C_DIM" "$(t notify_card)" "$C_RESET" ;;
    keys) cmd_keys ;;
    db) printf '  %s%s%s\n' "$C_DIM" "$(t db_card)" "$C_RESET" ;;
    run)
      if item=$(run_root); then
        printf '  %s%s%s\n\n' "$C_DIM" "$(printf '%s' "$item" | tr -d '[:cntrl:]')" "$C_RESET"
        run_tasks "$item" | head -n 14 | awk -F '\t' '{ printf "  %-12s \033[2m%s\033[0m\n", $1, $2 }'
      else
        printf '  %s%s%s\n' "$C_DIM" "$(t run_none)" "$C_RESET"
      fi
      ;;
    new) printf '%s\n' "$NEW_TEMPLATES" | head -n 24 | awk '{ $1 = $2 = ""; sub(/^ +/, ""); printf (NR % 2 ? "  %-26s" : "%s\n"), $0 }' ;;
    guide) guide_show start ;;
    ssh)
      item=$(ssh_hosts | head -n 14)
      printf '%s\n' "${item:-$(t ssh_usage)}" | sed 's/^/  /'
      ;;
    sync) if _sync_ready; then cmd_sync list; else printf '  %s%s%s\n' "$C_DIM" "$(t sync_intro)" "$C_RESET"; fi ;;
    container)
      item=$(container_list | head -n 14 | awk -F '\t' '{ printf "  %-24s \033[2m%s\033[0m\n", $2, $3 }')
      printf '%s\n' "${item:-  $(t container_none)}"
      ;;
    ai)
      active=$(ai_provider)
      for item in $AI_PROVIDERS; do
        if [ "$item" = "$active" ]; then
          printf '  %s●%s %s %s%s%s\n' "$C_OK" "$C_RESET" "$(ai_label "$item")" "$C_DIM" "$(ai_model "$item")" "$C_RESET"
        else
          printf '  %s○%s %s\n' "$C_DIM" "$C_RESET" "$(ai_label "$item")"
        fi
      done
      printf '\n  %s%s%s\n' "$C_DIM" "$(t ai_card)" "$C_RESET"
      ;;
    lang)
      for item in $(i18n_available); do
        active=' '
        [ "$item" != "$NOCTRA_LANG" ] || active="$C_OK●$C_RESET"
        printf '  %s %s\n' "$active" "$(lang_name "$item")"
      done
      ;;
    stack)
      for item in $(stack_available); do
        active="$C_DIM○$C_RESET"
        ! stack_enabled "$item" || active="$C_OK●$C_RESET"
        printf '  %s %-9s %s%s%s\n' "$active" "$item" "$C_DIM" \
          "$(stack_tools "$item")" "$C_RESET"
      done
      ;;
    project)
      project_recent | head -n 14 | while IFS= read -r item; do
        printf '  %s󰊢%s %-24s %s%s%s\n' "$C_ACCENT" "$C_RESET" "$(basename "$item")" "$C_DIM" \
          "$(project_log "$item" -1 --format='%cr')" "$C_RESET"
      done
      ;;
    update) git -C "$NOCTRA_HOME" log -8 --color=always --format='  %C(magenta)%h%C(reset) %s %C(dim)%cr%C(reset)' ;;
    restore) cmd_restore | head -n 14 ;;
  esac
}

cmd_hub() {
  local choice status self header
  header=$(printf '\e[2m%s\e[0m' "$(t pick_hint)")
  # In a narrower window fzf would cut the logo.
  [ "$(tput cols 2>/dev/null || echo 80)" -lt "$LOGO_COLUMNS" ] || header=$(logo && printf '\n%s' "$header")
  self=$(printf '%q' "$NOCTRA_HOME/bin/noctra")
  if ! has fzf || [ ! -t 0 ] || [ ! -t 1 ]; then
    usage
    return 0
  fi
  motion_logo
  while :; do
    choice=$(_hub_items | pick "NOCTRA $NOCTRA_VERSION" "$header" --ansi --gap 1 --gap-line ' ' --no-separator \
      --preview "$self _card {1}" --preview-window 'right,46%,border-left,<46(hidden)') || return 0
    clear
    status=0
    case $choice in
      theme) theme_pick ;;
      motion) cmd_motion toggle ;;
      backdrop)
        backdrop_pick
        continue
        ;;
      notify) cmd_notify toggle ;;
      dash | gadgets | db | scene)
        # They have a screen of their own, so there is nothing to read afterwards.
        if gadgets_python; then
          if "$NOCTRA_HOME/bin/noctra" "$choice" || [ "$choice" != db ]; then continue; fi
          # Why there is no database to look at.
          printf '\n  %s%s%s' "$C_DIM" "$(t press_key)" "$C_RESET"
          read -rsn1 || return 0
          continue
        fi
        t gadgets_python
        ;;
      lang) lang_pick ;;
      stack) stack_pick ;;
      guide)
        guide_pick
        continue
        ;;
      project)
        cmd_project
        return
        ;;
      ai)
        cmd_ai
        return
        ;;
      # A child process, so that a failing command does not end the menu.
      # Ctrl+C stops the command only.
      *)
        trap : INT
        "$NOCTRA_HOME/bin/noctra" "$choice" || status=$?
        trap - INT
        ;;
    esac
    [ "$status" -eq 0 ] || warn "$(t step_failed)"
    printf '\n  %s%s%s' "$C_DIM" "$(t press_key)" "$C_RESET"
    read -rsn1 || return 0
  done
}

# First name for the greeting: setting, then account, then login name.
user_name() {
  local name
  name=$(conf_get name)
  if [ -z "$name" ]; then
    if [ "$OS" = macos ]; then
      name=$(id -F 2>/dev/null) || true
    else
      name=$(getent passwd "$(id -un)" | cut -d: -f5 | cut -d, -f1) || true
    fi
    name=${name%% *}
  fi
  printf '%s' "${name:-$(id -un)}"
}

# Texts and colours for the Zsh welcome view, prepared so the shell starts without subprocesses.
shell_strings() {
  local i key
  mkdir -p "$NOCTRA_CACHE"
  theme_load "$1"
  {
    printf 'typeset -gA _noctra_t _noctra_colors\n'
    for key in morning day evening night; do
      printf '_noctra_t[%s]=%q\n' "$key" "$(t "greet_$key")"
    done
    for key in $NOCTRA_COMMANDS; do
      printf '_noctra_t[help_%s]=%q\n' "$key" "$(t "help_$key")"
    done
    printf '_noctra_t[name]=%q\n' "$(user_name)"
    printf '_noctra_t[k_Tab]=%q\n_noctra_t[k_^R]=%q\n_noctra_t[k_p]=%q\n' "$(t hint_tab)" "$(t hint_history)" "$(t hint_project)"
    printf '_noctra_t[k_v]=%q\n_noctra_t[k_lg]=%q\n_noctra_t[k_y]=%q\n_noctra_t[k_noctra]=%q\n' "$(t hint_editor)" Git "$(t hint_files)" "$(t hint_menu)"
    for i in 0 1 2 3 4 5; do
      printf "_noctra_colors[grad%d]=\$'\\\\e[38;2;%sm'\n" $((i + 1)) "$(mix "$PINK" "$BLUE" $((i * 20)))"
    done
    printf "_noctra_colors[fg]=\$'\\\\e[1;38;2;%sm'\n" "$(mix "$FG" "$FG" 0)"
    printf "_noctra_colors[muted]=\$'\\\\e[38;2;%sm'\n" "$(mix "$MUTED" "$MUTED" 0)"
    printf "_noctra_colors[key]=\$'\\\\e[1;38;2;%s;48;2;%sm'\n" "$(mix "$ACCENT" "$ACCENT" 0)" "$(mix "$BG_SEL" "$BG_SEL" 0)"
  } >"$NOCTRA_CACHE/strings.zsh.$$"
  mv -f "$NOCTRA_CACHE/strings.zsh.$$" "$NOCTRA_CACHE/strings.zsh"
}
