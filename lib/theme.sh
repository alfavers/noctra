# shellcheck shell=bash
# One palette in themes/<name>.sh generates the colours of every tool.

THEME_DIR=$NOCTRA_CACHE/theme

# Themes of the user. They are data and never run: they can come from somebody else.
THEME_OWN=$NOCTRA_CONFIG/themes

theme_available() {
  local file
  {
    for file in "$NOCTRA_HOME"/themes/*.sh; do basename "$file" .sh; done
    for file in "$THEME_OWN"/*.theme; do
      [ -f "$file" ] || continue
      file=$(basename "$file" .theme)
      ! theme_is_own "$file" || printf '%s\n' "$file"
    done
  } | LC_ALL=C sort -u
}

_theme_name() { matches "$1" '^[a-z][a-z0-9-]{0,23}$'; }

# A file cannot take the place of a theme of Noctra or of a command. The same names as good_name in agent/noctra_theme.py.
_theme_free() {
  case $1 in auto | new | edit | check | import | remove | list | show | help) return 1 ;; esac
  _theme_name "$1" && [ ! -e "$NOCTRA_HOME/themes/$1.sh" ]
}

theme_is_own() { _theme_free "$1" && [ -f "$THEME_OWN/$1.theme" ]; }

# Only colours and comments. Nothing else goes to other computers or comes from them.
theme_valid() { # file
  [ -f "$1" ] && [ "$(wc -c <"$1")" -le 4000 ] && grep -qE '^BG=#[0-9a-fA-F]{6}' "$1" &&
    ! LC_ALL=C grep -qvE '^(#.*|[[:space:]]*|(THEME_KIND=(dark|light)|[A-Z_]+=#[0-9a-fA-F]{6})([[:space:]].*)?)$' "$1"
}

# Sets the colours as variables. What a file of the user lacks comes from a theme of Noctra.
theme_load() { # name
  local key value
  if ! theme_is_own "$1"; then
    if _theme_name "$1" && [ -f "$NOCTRA_HOME/themes/$1.sh" ]; then set -- "$1"; else set -- night; fi
    # shellcheck source=/dev/null
    . "$NOCTRA_HOME/themes/$1.sh"
    return
  fi
  if grep -q '^THEME_KIND=light' "$THEME_OWN/$1.theme"; then key=dawn; else key=night; fi
  # shellcheck source=/dev/null
  . "$NOCTRA_HOME/themes/$key.sh"
  while IFS='=' read -r key value || [ -n "$key" ]; do
    # Anything behind the colour, such as a comment.
    value=${value%%[!#0123456789abcdefABCDEF]*}
    case $key in
      BG | BG_ALT | BG_SEL | FG | FG_DIM | MUTED | RED | ORANGE | YELLOW | GREEN | CYAN | BLUE | PURPLE | PINK | ACCENT | DIFF_ADD | DIFF_ADD_EMPH | DIFF_DEL | DIFF_DEL_EMPH) ;;
      *) continue ;;
    esac
    case $value in
      '#'[0123456789abcdefABCDEF][0123456789abcdefABCDEF][0123456789abcdefABCDEF][0123456789abcdefABCDEF][0123456789abcdefABCDEF][0123456789abcdefABCDEF]) printf -v "$key" '%s' "$value" ;;
    esac
  done <"$THEME_OWN/$1.theme"
}

theme_title() { printf '%s%s' "$(printf '%s' "$1" | cut -c1 | LC_ALL=C tr '[:lower:]' '[:upper:]')" "$(printf '%s' "$1" | cut -c2-)"; }

# The 16 colours of the loaded theme in ANSI, in the order of their numbers.
theme_ansi() {
  local black
  # Black and white must stay readable on the background of the theme.
  if [ "$THEME_KIND" = dark ]; then
    black=$BG_ALT ANSI_WHITE=$FG_DIM
  else
    black=$FG ANSI_WHITE=$MUTED
  fi
  ANSI="$black $RED $GREEN $YELLOW $BLUE $PURPLE $CYAN $ANSI_WHITE $MUTED $RED $GREEN $ORANGE $BLUE $PINK $CYAN $FG"
}

# Only one change of the theme at a time: the service of "noctra theme auto" can come at any moment.
theme_alone() ( # command
  lock=$NOCTRA_CACHE/theme.lock try=0
  if ! mkdir -p "$NOCTRA_CACHE" 2>/dev/null || [ ! -w "$NOCTRA_CACHE" ]; then
    err "$(t block_failed "$NOCTRA_CACHE")"
    exit 1
  fi
  until mkdir "$lock" 2>/dev/null; do
    try=$((try + 1))
    other=$(cat "$lock/pid" 2>/dev/null) || other=
    # Left behind after a crash.
    if [ "$try" -ge 300 ] || { [ -n "$other" ] && ! kill -0 "$other" 2>/dev/null; }; then
      if mv "$lock" "$lock.$$" 2>/dev/null; then rm -rf "$lock.$$"; elif [ "$try" -ge 300 ]; then exit 1; fi
    fi
    sleep 0.1
  done
  trap 'rm -rf "$lock"' EXIT
  printf '%s\n' "$$" >"$lock/pid"
  "$@"
)

# These three run through theme_alone.
theme_change() { # name
  theme_render "$1" && conf_set theme "$1" && theme_reload
}
theme_refresh() { theme_render "$(conf_get theme night)" && theme_reload; }
theme_preview() { theme_render "$1" && theme_reload; }

theme_render() { # name
  local out=$THEME_DIR black white
  theme_load "$1"
  mkdir -p "$out"
  # The other files are left over from a killed run.
  rm -f "$out/name" "$out"/theme.zsh.[0-9]*
  shell_strings "$1"
  theme_ansi
  black=${ANSI%% *} white=$ANSI_WHITE

  cat >"$out/kitty.conf" <<EOF
background $BG
foreground $FG
cursor $ACCENT
cursor_text_color $BG
selection_background $BG_SEL
selection_foreground $FG
url_color $CYAN
active_border_color $ACCENT
inactive_border_color $BG_SEL
bell_border_color $ORANGE
tab_bar_background $BG_ALT
active_tab_background $ACCENT
active_tab_foreground $BG
inactive_tab_background $BG_ALT
inactive_tab_foreground $FG_DIM
color0 $black
color1 $RED
color2 $GREEN
color3 $YELLOW
color4 $BLUE
color5 $PURPLE
color6 $CYAN
color7 $white
color8 $MUTED
color9 $RED
color10 $GREEN
color11 $ORANGE
color12 $BLUE
color13 $PINK
color14 $CYAN
color15 $FG

# Here and not in the template: kitty needs the absolute path.
map kitty_mod+i kitten "$NOCTRA_HOME/config/kitty/side.py"
EOF

  motion_render "$out"
  terminal_render "$out" "$black" "$white"
  backdrop_render "$out"
  # shellcheck disable=SC2086
  gnome_render "$1" $ANSI
  # shellcheck disable=SC2086
  linux_render "$out" $ANSI
  # shellcheck disable=SC2086
  apple_render "$1" $ANSI

  cat >"$out/tmux.conf" <<EOF
set -g status-style "bg=$BG_ALT,fg=$FG_DIM"
set -g status-left "#[fg=$BG,bg=$ACCENT,bold] #S #[default] "
set -g status-right "#{?client_prefix,#[fg=$BG]#[bg=$ORANGE] PREFIX #[default] ,}#[fg=$FG_DIM]%H:%M "
set -g window-status-format "#[fg=$MUTED] #I #W "
set -g window-status-current-format "#[fg=$FG,bg=$BG_SEL,bold] #I #W "
set -g pane-border-style "fg=$BG_SEL"
set -g pane-active-border-style "fg=$ACCENT"
set -g message-style "bg=$BG_SEL,fg=$FG"
set -g mode-style "bg=$BG_SEL,fg=$FG"
EOF
  gadgets_render "$out"

  {
    printf '# Generated by Noctra. Change the template or the palette instead.\n'
    sed -n '/^\[palettes/q;p' "$NOCTRA_HOME/config/starship/starship.toml"
    cat <<EOF
[palettes.noctra]
bg = "$BG"
bg_alt = "$BG_ALT"
bg_sel = "$BG_SEL"
fg = "$FG"
dim = "$FG_DIM"
muted = "$MUTED"
red = "$RED"
orange = "$ORANGE"
yellow = "$YELLOW"
green = "$GREEN"
cyan = "$CYAN"
blue = "$BLUE"
purple = "$PURPLE"
pink = "$PINK"
accent = "$ACCENT"
EOF
  } >"$out/starship.toml"

  cat >"$out/git.conf" <<EOF
[delta]
	$THEME_KIND = true
	syntax-theme = ansi
	file-style = "bold $ACCENT"
	file-decoration-style = "$BG_SEL ul"
	hunk-header-style = "$FG_DIM"
	hunk-header-decoration-style = "none"
	line-numbers-minus-style = "$RED"
	line-numbers-plus-style = "$GREEN"
	line-numbers-zero-style = "$MUTED"
	minus-style = "syntax $DIFF_DEL"
	minus-emph-style = "syntax $DIFF_DEL_EMPH"
	plus-style = "syntax $DIFF_ADD"
	plus-emph-style = "syntax $DIFF_ADD_EMPH"
EOF

  cat >"$out/lazygit.yml" <<EOF
gui:
  theme:
    activeBorderColor: ["$ACCENT", bold]
    inactiveBorderColor: ["$MUTED"]
    selectedLineBgColor: ["$BG_SEL"]
    optionsTextColor: ["$BLUE"]
    defaultFgColor: ["$FG"]
    unstagedChangesColor: ["$RED"]
    inactiveViewSelectedLineBgColor: ["$BG_ALT"]
    searchingActiveBorderColor: ["$ORANGE", bold]
    cherryPickedCommitFgColor: ["$BG"]
    cherryPickedCommitBgColor: ["$CYAN"]
  nerdFontsVersion: "3"
  colorScheme: $THEME_KIND
git:
  diffRenderers:
    - name: delta
      command: "if command -v delta >/dev/null 2>&1; then exec delta --paging=never; else exec cat; fi"
    - type: extDiff
      command: difft --color=always --background={{colorScheme}} --context={{diffContext}}
disableStartupPopups: true
EOF

  # btop: colours run from calm to alarming.
  {
    printf 'theme[main_bg]="%s"\n' "$BG"
    printf 'theme[main_fg]="%s"\ntheme[title]="%s"\ntheme[selected_fg]="%s"\n' "$FG_DIM" "$FG" "$FG"
    printf 'theme[selected_bg]="%s"\ntheme[div_line]="%s"\ntheme[meter_bg]="%s"\n' "$BG_SEL" "$BG_SEL" "$BG_SEL"
    printf 'theme[hi_fg]="%s"\ntheme[proc_misc]="%s"\n' "$ACCENT" "$CYAN"
    printf 'theme[inactive_fg]="%s"\ntheme[graph_text]="%s"\n' "$MUTED" "$MUTED"
    printf 'theme[%s_box]="%s"\n' cpu "$PURPLE" mem "$GREEN" net "$CYAN" proc "$BLUE"
    printf 'theme[%s_start]="%s"\ntheme[%s_mid]="%s"\ntheme[%s_end]="%s"\n' \
      temp "$CYAN" temp "$YELLOW" temp "$RED" cpu "$BLUE" cpu "$PURPLE" cpu "$PINK" \
      free "$GREEN" free "$GREEN" free "$CYAN" cached "$BLUE" cached "$BLUE" cached "$CYAN" \
      available "$YELLOW" available "$YELLOW" available "$ORANGE" used "$PURPLE" used "$PINK" used "$RED" \
      download "$BLUE" download "$CYAN" download "$GREEN" upload "$PURPLE" upload "$PINK" upload "$RED" \
      process "$BLUE" process "$PURPLE" process "$PINK"
  } >"$out/noctra.theme"

  # Not in the cache: yazi also keeps its plugins and settings in this folder.
  mkdir -p "$NOCTRA_CONFIG/yazi"
  [ -e "$NOCTRA_CONFIG/yazi/yazi.toml" ] || cp "$NOCTRA_HOME/config/yazi/yazi.toml" "$NOCTRA_CONFIG/yazi/yazi.toml"
  cat >"$NOCTRA_CONFIG/yazi/theme.toml" <<EOF
# Generated by Noctra, overwritten with every theme change.
[mgr]
cwd = { fg = "$ACCENT", bold = true }
find_keyword = { fg = "$YELLOW", bold = true, underline = true }
find_position = { fg = "$PINK", bold = true }
marker_copied = { fg = "$GREEN", bg = "$GREEN" }
marker_cut = { fg = "$RED", bg = "$RED" }
marker_marked = { fg = "$CYAN", bg = "$CYAN" }
marker_selected = { fg = "$YELLOW", bg = "$YELLOW" }
count_copied = { fg = "$BG", bg = "$GREEN" }
count_cut = { fg = "$BG", bg = "$RED" }
count_selected = { fg = "$BG", bg = "$YELLOW" }
border_style = { fg = "$BG_SEL" }

[tabs]
active = { fg = "$BG", bg = "$ACCENT", bold = true }
inactive = { fg = "$FG_DIM", bg = "$BG_ALT" }

[mode]
normal_main = { fg = "$BG", bg = "$ACCENT", bold = true }
normal_alt = { fg = "$FG", bg = "$BG_SEL" }
select_main = { fg = "$BG", bg = "$GREEN", bold = true }
select_alt = { fg = "$FG", bg = "$BG_SEL" }
unset_main = { fg = "$BG", bg = "$RED", bold = true }
unset_alt = { fg = "$FG", bg = "$BG_SEL" }

[indicator]
parent = { fg = "$FG", bg = "$BG_ALT" }
current = { fg = "$FG", bg = "$BG_SEL", bold = true }

[status]
perm_sep = { fg = "$MUTED" }
perm_type = { fg = "$BLUE" }
perm_read = { fg = "$YELLOW" }
perm_write = { fg = "$RED" }
perm_exec = { fg = "$GREEN" }
progress_normal = { fg = "$BLUE", bg = "$BG_ALT" }
progress_error = { fg = "$RED", bg = "$BG_ALT" }

[which]
border = { fg = "$ACCENT" }
cand = { fg = "$ACCENT" }
rest = { fg = "$MUTED" }
desc = { fg = "$FG" }
separator_style = { fg = "$MUTED" }

[confirm]
border = { fg = "$ACCENT" }
title = { fg = "$ACCENT" }

[spot]
border = { fg = "$ACCENT" }
title = { fg = "$ACCENT" }

[pick]
border = { fg = "$ACCENT" }
active = { fg = "$ACCENT", bold = true }

[input]
border = { fg = "$ACCENT" }

[cmp]
border = { fg = "$ACCENT" }

[tasks]
border = { fg = "$ACCENT" }
hovered = { fg = "$ACCENT", bold = true }

[help]
border = { fg = "$ACCENT" }
EOF

  # Markdown in glow, gh and the AI agent.
  cat >"$out/glow.json" <<EOF
{
  "document": { "block_prefix": "\n", "block_suffix": "\n", "color": "$FG", "margin": 2 },
  "block_quote": { "indent": 1, "indent_token": "▌ ", "color": "$FG_DIM" },
  "paragraph": {}, "text": {}, "table": {}, "html_block": {}, "html_span": {}, "definition_list": {}, "definition_term": {},
  "list": { "level_indent": 2 },
  "heading": { "block_suffix": "\n", "color": "$ACCENT", "bold": true },
  "h1": { "prefix": " ", "suffix": " ", "color": "$BG", "background_color": "$ACCENT", "bold": true },
  "h2": { "color": "$ACCENT" }, "h3": { "color": "$BLUE" }, "h4": { "color": "$CYAN" }, "h5": { "color": "$FG" },
  "h6": { "color": "$FG_DIM", "bold": false },
  "strikethrough": { "crossed_out": true }, "emph": { "italic": true }, "strong": { "bold": true },
  "hr": { "color": "$MUTED", "format": "\n────────\n" },
  "item": { "block_prefix": "• " }, "enumeration": { "block_prefix": ". " },
  "task": { "ticked": "✓ ", "unticked": "○ " },
  "link": { "color": "$CYAN", "underline": true }, "link_text": { "color": "$BLUE", "bold": true },
  "image": { "color": "$CYAN", "underline": true }, "image_text": { "color": "$MUTED", "format": "{{.text}} →" },
  "code": { "prefix": " ", "suffix": " ", "color": "$ACCENT", "background_color": "$BG_ALT" },
  "code_block": {
    "color": "$FG", "margin": 4,
    "chroma": {
      "text": { "color": "$FG" }, "name": { "color": "$FG" }, "punctuation": { "color": "$FG_DIM" },
      "error": { "color": "$RED" }, "comment": { "color": "$MUTED" }, "comment_preproc": { "color": "$CYAN" },
      "keyword": { "color": "$PURPLE" }, "keyword_reserved": { "color": "$PURPLE" }, "keyword_namespace": { "color": "$PINK" },
      "keyword_type": { "color": "$YELLOW" }, "operator": { "color": "$CYAN" },
      "name_builtin": { "color": "$CYAN" }, "name_tag": { "color": "$PINK" }, "name_attribute": { "color": "$YELLOW" },
      "name_class": { "color": "$YELLOW" }, "name_decorator": { "color": "$ORANGE" }, "name_function": { "color": "$BLUE" },
      "literal_number": { "color": "$ORANGE" }, "literal_string": { "color": "$GREEN" }, "literal_string_escape": { "color": "$PINK" },
      "generic_deleted": { "color": "$RED" }, "generic_inserted": { "color": "$GREEN" }, "generic_subheading": { "color": "$MUTED" }
    }
  }
}
EOF

  # In one step: open shells read it at any moment.
  cat >"$out/theme.zsh.$$" <<EOF
export GLAMOUR_STYLE=$(printf '%q' "$out/glow.json")
export BAT_THEME=ansi
export NOCTRA_THEME_KIND=$THEME_KIND
_noctra_fzf_colors='bg:-1,bg+:$BG_SEL,fg:$FG_DIM,fg+:$FG,hl:$ACCENT,hl+:$ACCENT,border:$BG_SEL,header:$BLUE,info:$MUTED,marker:$GREEN,pointer:$ACCENT,prompt:$ACCENT,spinner:$PINK,gutter:-1'
ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=$MUTED'
typeset -gA ZSH_HIGHLIGHT_STYLES
ZSH_HIGHLIGHT_STYLES[command]='fg=$BLUE'
ZSH_HIGHLIGHT_STYLES[builtin]='fg=$CYAN'
ZSH_HIGHLIGHT_STYLES[function]='fg=$BLUE'
ZSH_HIGHLIGHT_STYLES[alias]='fg=$BLUE'
ZSH_HIGHLIGHT_STYLES[precommand]='fg=$PINK'
ZSH_HIGHLIGHT_STYLES[unknown-token]='fg=$RED'
ZSH_HIGHLIGHT_STYLES[path]='fg=$FG,underline'
ZSH_HIGHLIGHT_STYLES[single-quoted-argument]='fg=$GREEN'
ZSH_HIGHLIGHT_STYLES[double-quoted-argument]='fg=$GREEN'
ZSH_HIGHLIGHT_STYLES[single-hyphen-option]='fg=$ORANGE'
ZSH_HIGHLIGHT_STYLES[double-hyphen-option]='fg=$ORANGE'
ZSH_HIGHLIGHT_STYLES[comment]='fg=$MUTED'
_noctra_look=$(if look_on && ! look_watched; then echo 1; else echo 0; fi)
EOF
  mv -f "$out/theme.zsh.$$" "$out/theme.zsh"

  cat >"$out/palette.lua" <<EOF
return {
  kind = "$THEME_KIND",
  bg = "$BG", bg_alt = "$BG_ALT", bg_sel = "$BG_SEL", fg = "$FG", fg_dim = "$FG_DIM", muted = "$MUTED",
  red = "$RED", orange = "$ORANGE", yellow = "$YELLOW", green = "$GREEN", cyan = "$CYAN",
  blue = "$BLUE", purple = "$PURPLE", pink = "$PINK", accent = "$ACCENT",
  motion = $([ -e "$out/still" ] && echo false || echo true),
  diff_add = "$DIFF_ADD", diff_del = "$DIFF_DEL", diff_text = "$DIFF_ADD_EMPH",
}
EOF
  # Complete only from here on.
  printf '%s\n' "$1" >"$out/name"
}

# Running programs pick up the new colours without a restart.
theme_reload() {
  terminal_recolor
  # With another home folder, for example in a test, the open windows belong to somebody else.
  real_home && [ -z "${NOCTRA_SETTINGS_TEST:-}" ] || return 0
  if has tmux && tmux info >/dev/null 2>&1; then
    tmux source-file "$THEME_DIR/tmux.conf" || true
  fi
  if has tmux && tmux -L noctra-ai info >/dev/null 2>&1; then
    tmux -L noctra-ai source-file "$THEME_DIR/tmux.conf" || true
  fi
  if has pkill; then
    pkill -USR1 -u "$(id -u)" -x kitty || true
  fi
}

# The assistant. It writes the file, here the theme is applied.
theme_make() { # new|edit|check|import ...
  local file name old='' before='' status=0
  gadgets_python || {
    err "$(t gadgets_python)"
    return 1
  }
  file=$(mktemp) || return 1
  for name in "$@"; do
    if theme_is_own "$name"; then
      before=$THEME_OWN/$name.theme old=$file.old
      cp "$before" "$old" || {
        rm -f "$file" "$old"
        return 1
      }
    fi
  done
  # -E: a PYTHONPATH of the project must not bring other modules in.
  NOCTRA_THEME_RESULT=$file NOCTRA_LANG=$NOCTRA_LANG python3 -E "$NOCTRA_HOME/agent/noctra_theme.py" "$@" || status=$?
  name=$(cat "$file")
  # Only what really was replaced.
  if [ -n "$old" ] && ! cmp -s "$old" "$before" && ! backup_file "$before" "$old"; then
    # Without a backup nothing changes. The copy stays if even that fails.
    if cat "$old" >"$before"; then
      rm -f "$old"
      err "$(t theme_unchanged "$before")"
    else
      err "$(t theme_kept "$old")"
    fi
    rm -f "$file"
    return 1
  fi
  rm -f "$file" "$file.old"
  if [ -n "$name" ]; then
    if [ "$name" = "$(conf_get theme night)" ]; then
      theme_alone theme_refresh
      apple_switch "$name"
      ok "$(t theme_set "$name")"
    elif [ "$1" = check ] || look_on; then
      ok "$(t theme_saved "$name" "$name")"
    else
      cmd_theme "$name" || return
    fi
  fi
  case $1:$status in
    check:3 | import:3)
      name=${name:-$2}
      if theme_is_own "$name"; then info "$(t theme_repair "$name")"; fi
      [ "$1" = import ]
      ;;
    # Left without saving.
    new:4 | edit:4) return 0 ;;
    *) return "$status" ;;
  esac
}

# Deletes the file of a theme and what was made from it. Sets THEME_OTHER to the one that takes its place.
theme_drop() { # name
  local key
  THEME_OTHER=night
  [ "$(theme_kind "$1")" = dark ] || THEME_OTHER=dawn
  apple_forget "$1"
  backup_file "$THEME_OWN/$1.theme" && rm -f "$THEME_OWN/$1.theme" "$PTYXIS_PALETTES/noctra-$1.palette" "$THEME_DIR/$(_apple_name "$1").terminal" || return 1
  for key in theme theme_light theme_dark; do [ "$(conf_get "$key")" != "$1" ] || conf_set "$key" "$THEME_OTHER" || return 1; done
}

theme_remove() { # name
  local current
  if [ -z "$1" ]; then
    err "$(t theme_usage)"
    return 2
  fi
  if ! theme_is_own "$1"; then
    if theme_available | in_list "$1"; then err "$(t theme_builtin "$1")"; else err "$(t theme_unknown "$1" "$(theme_available | tr '\n' ' ')")"; fi
    return 2
  fi
  confirm "$(t theme_remove_ask "$1")" || return 1
  current=$(conf_get theme)
  theme_drop "$1" || return 1
  if [ "$current" = "$1" ]; then
    theme_alone theme_change "$THEME_OTHER"
    apple_switch "$THEME_OTHER"
    ok "$(t theme_removed "$1") $(t theme_set "$THEME_OTHER")"
  else
    ok "$(t theme_removed "$1")"
  fi
}

cmd_theme() {
  local name=${1:-} item current
  current=$(conf_get theme night)
  if [ -z "$name" ]; then
    if [ -t 0 ] && [ -t 1 ] && has fzf; then
      theme_pick
      return
    fi
    ! look_on || printf '* auto\n'
    for item in $(theme_available); do
      [ "$item" = "$current" ] && printf '* %s\n' "$item" || printf '  %s\n' "$item"
    done
    return 0
  fi
  case $name in
    auto)
      shift
      look_auto "$@"
      return
      ;;
    new | edit | check | import)
      theme_make "$@"
      return
      ;;
    remove)
      theme_remove "${2:-}"
      return
      ;;
  esac
  if ! theme_available | in_list "$name"; then
    err "$(t theme_unknown "$name" "$(theme_available | tr '\n' ' ')")"
    return 2
  fi
  look_off
  theme_alone theme_change "$name"
  apple_switch "$name"
  ok "$(t theme_set "$name")"
}
