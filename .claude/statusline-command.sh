#!/bin/bash
# Status line approximating the Starship (catppuccin_mocha powerline) prompt.
input=$(cat)

# j FILTER: print the value, or nothing when missing/null/error (never fails the line)
j() { printf '%s' "$input" | jq -r "($1) // empty" 2>/dev/null; }
# jb FILTER: print 1 only when the field is boolean true
jb() { printf '%s' "$input" | jq -r "if ($1) == true then \"1\" else empty end" 2>/dev/null; }
# fmt_tok N: 12345 -> 12k
fmt_tok() { awk -v n="$1" 'BEGIN{ if (n+0>=1000000) printf "%.1fM", n/1000000; else if (n+0>=1000) printf "%.0fk", n/1000; else printf "%d", n }'; }
# fmt_dur MS: 125000 -> 2m5s
fmt_dur() { awk -v ms="$1" 'BEGIN{ s=int(ms/1000); h=int(s/3600); m=int((s%3600)/60); s=s%60; if (h>0) printf "%dh%dm", h, m; else if (m>0) printf "%dm%ds", m, s; else printf "%ds", s }'; }
# fmt_reset EPOCH: local HH:MM
fmt_reset() { date -r "$1" +%H:%M 2>/dev/null || date -d "@$1" +%H:%M 2>/dev/null; }

cwd=$(j '.workspace.current_dir // .cwd')
project_dir=$(j '.workspace.project_dir')
model=$(j '.model.display_name')
model_id=$(j '.model.id')
effort=$(j '(.effort.level? // .effort_level? // (.effort | strings) // .reasoning_effort? // .thinking.effort?) | strings')
used=$(j '.context_window.used_percentage')
remaining=$(j '.context_window.remaining_percentage')
ctx_size=$(j '.context_window.context_window_size')
tok_in=$(j '.context_window.total_input_tokens')
tok_out=$(j '.context_window.total_output_tokens')
exceeds200=$(jb '.exceeds_200k_tokens')
session_id=$(j '.session_id')
transcript=$(j '.transcript_path')
version=$(j '.version')
style=$(j '.output_style.name')
cost=$(j '.cost.total_cost_usd')
dur_ms=$(j '.cost.total_duration_ms')
api_ms=$(j '.cost.total_api_duration_ms')
lines_add=$(j '.cost.total_lines_added')
lines_rm=$(j '.cost.total_lines_removed')
rl5=$(j '.rate_limits.five_hour.used_percentage')
rl5_reset=$(j '.rate_limits.five_hour.resets_at')
rl7=$(j '.rate_limits.seven_day.used_percentage')
rl7_reset=$(j '.rate_limits.seven_day.resets_at')
vim_mode=$(j '.vim.mode')
agent=$(j '.agent.name')
wt_name=$(j '.worktree.name')
wt_branch=$(j '.worktree.branch')
wt_repo_wt=$(j '.workspace.git_worktree')

user=$(whoami)

# Directory: current directory name only, ~ in the home folder, Documents icon
if [ "$cwd" = "$HOME" ]; then
  dir="~"
elif [ "$cwd" = "/" ]; then
  dir="/"
else
  dir=$(basename "$cwd")
fi
dir=${dir//Documents/$'\xf3\xb0\x88\x99'}

# Git branch and short status (no optional locks)
branch=""; gstat=""
if [ -n "$cwd" ] && git -C "$cwd" --no-optional-locks rev-parse --git-dir >/dev/null 2>&1; then
  branch=$(git -C "$cwd" --no-optional-locks symbolic-ref --short HEAD 2>/dev/null || git -C "$cwd" --no-optional-locks rev-parse --short HEAD 2>/dev/null)
  porcelain=$(git -C "$cwd" --no-optional-locks status --porcelain 2>/dev/null)
  if [ -n "$porcelain" ]; then
    echo "$porcelain" | grep -q '^??' && gstat="${gstat}?"
    echo "$porcelain" | grep -q '^[MADRC]' && gstat="${gstat}+"
    echo "$porcelain" | grep -q '^.[MD]' && gstat="${gstat}!"
  fi
  # ahead/behind vs upstream (silent when no upstream)
  ab=$(git -C "$cwd" --no-optional-locks rev-list --left-right --count '@{upstream}...HEAD' 2>/dev/null)
  if [ -n "$ab" ]; then
    behind=${ab%%[[:space:]]*}; ahead=${ab##*[[:space:]]}
    [ "${ahead:-0}" -gt 0 ] 2>/dev/null && gstat="${gstat}⇡${ahead}"
    [ "${behind:-0}" -gt 0 ] 2>/dev/null && gstat="${gstat}⇣${behind}"
  fi
  # stash count
  stashes=$(git -C "$cwd" --no-optional-locks stash list 2>/dev/null | wc -l | tr -d ' ')
  [ "${stashes:-0}" -gt 0 ] 2>/dev/null && gstat="${gstat} ≡${stashes}"
fi

# Colors (catppuccin mocha, truecolor)
fg_crust='\033[38;2;17;17;27m'
red='38;2;243;139;168'; bg_red='48;2;243;139;168'
peach='38;2;250;179;135'; bg_peach='48;2;250;179;135'
yellow='38;2;249;226;175'; bg_yellow='48;2;249;226;175'
green='38;2;166;227;161'; bg_green='48;2;166;227;161'
lav='38;2;180;190;254'; bg_lav='48;2;180;190;254'
rst='\033[0m'
sep=$'\xee\x82\xb0'   # U+E0B0
cap=$'\xee\x82\xb6'   # U+E0B6
bicon=$'\xee\x82\xa0' # U+E0A0 git branch

out="\033[${red}m${cap}${rst}\033[${bg_red}m${fg_crust}${user}${rst}"
out="${out}\033[${red};${bg_peach}m${sep}${rst}\033[${bg_peach}m${fg_crust} ${dir} ${rst}"
prev_fg="$peach"
if [ -n "$branch" ]; then
  out="${out}\033[${prev_fg};${bg_yellow}m${sep}${rst}\033[${bg_yellow}m${fg_crust} ${bicon} ${branch} ${gstat:+$gstat }${rst}"
  prev_fg="$yellow"
fi
t=$(date +%H:%M)
out="${out}\033[${prev_fg};${bg_lav}m${sep}${rst}\033[${bg_lav}m${fg_crust} ${t} ${rst}"
prev_fg="$lav"

pct() { printf '%.0f' "$1" 2>/dev/null; }

# seg BG_CODE FG_CODE TEXT: append a powerline segment; skipped when TEXT is empty
seg() {
  [ -n "$3" ] || return 0
  out="${out}\033[${prev_fg};${1}m${sep}${rst}\033[${1}m${fg_crust} ${3} ${rst}"
  prev_fg="$2"
}
# join TEXT: append to the group string with a " | " separator (ignores empty)
grp=""
g_reset() { grp=""; }
g_add() { [ -n "$1" ] && grp="${grp:+$grp | }$1"; return 0; }

# Extra catppuccin_mocha colors
mauve='38;2;203;166;247'; bg_mauve='48;2;203;166;247'
sapphire='38;2;116;199;236'; bg_sapphire='48;2;116;199;236'
maroon='38;2;235;160;172'; bg_maroon='48;2;235;160;172'
teal='38;2;148;226;213'; bg_teal='48;2;148;226;213'
blue='38;2;137;180;250'; bg_blue='48;2;137;180;250'

# Group 1 (mauve): model, vim, agent, worktree, style
g_reset
effort_cap=""
[ -n "$effort" ] && effort_cap="$(printf '%s' "${effort:0:1}" | tr '[:lower:]' '[:upper:]')${effort:1}"
g_add "${model}${effort_cap:+${model:+ }$effort_cap}"
[ -n "$vim_mode" ] && g_add "vim ${vim_mode}"
[ -n "$agent" ] && g_add "agent ${agent}"
wt="${wt_name:-$wt_repo_wt}"
[ -n "$wt" ] && g_add "wt ${wt}${wt_branch:+@$wt_branch}"
[ -n "$style" ] && [ "$style" != "default" ] && g_add "style ${style}"
seg "$bg_mauve" "$mauve" "$grp"

# Group 2a (sapphire): context as <x>% (<used>/<total>), e.g. 6% (61k/1.0M)
# <used> = context_window.total_input_tokens; falls back to used_percentage * window size
ctx=""
if [ -n "$used" ]; then
  ctx="$(pct "$used")%"
  used_tok="$tok_in"
  [ -z "$used_tok" ] && [ -n "$ctx_size" ] && used_tok=$(awk -v p="$used" -v s="$ctx_size" 'BEGIN{printf "%d", p*s/100}')
  if [ -n "$ctx_size" ]; then
    ctx="${ctx} (${used_tok:+$(fmt_tok "$used_tok")}/$(fmt_tok "$ctx_size"))"
  fi
  [ -n "$exceeds200" ] && ctx="${ctx} >200k!"
fi
seg "$bg_sapphire" "$sapphire" "$ctx"

# Group 2b (teal): tokens as <in>IN/<out>OUT, e.g. 61kIN/267OUT
toks=""
[ -n "$tok_in" ] && toks="$(fmt_tok "$tok_in") IN"
[ -n "$tok_out" ] && toks="${toks:+$toks/}$(fmt_tok "$tok_out") OUT"
seg "$bg_teal" "$teal" "$toks"

# Group 3a (green): cost alone
cost_txt=""
[ -n "$cost" ] && cost_txt="\$$(printf '%.2f' "$cost")"
seg "$bg_green" "$green" "$cost_txt"

# Group 3b (blue): durations, e.g. total: 11m11s | api: 2m24s
g_reset
[ -n "$dur_ms" ] && g_add "total: $(fmt_dur "$dur_ms")"
[ -n "$api_ms" ] && g_add "api: $(fmt_dur "$api_ms")"
seg "$bg_blue" "$blue" "$grp"

# Group 4 (maroon): rate limits
g_reset
if [ -n "$rl5" ]; then
  r="5h $(pct "$rl5")%"
  [ -n "$rl5_reset" ] && r="${r} @$(fmt_reset "$rl5_reset")"
  g_add "$r"
fi
if [ -n "$rl7" ]; then
  r="7d $(pct "$rl7")%"
  [ -n "$rl7_reset" ] && r="${r} @$(fmt_reset "$rl7_reset")"
  g_add "$r"
fi
seg "$bg_maroon" "$maroon" "$grp"

# Closing separator after the last segment
out="${out}\033[${prev_fg}m${sep}${rst}"

printf "%b" "$out"
