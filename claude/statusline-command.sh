#!/bin/bash
# Claude Code status line.
#
# Derived from the PS1 in ~/.bashrc:
#   export PS1="\[\e[33m\]\w\[\e[1;36m\](\$(git branch 2>/dev/null | grep '^*' | colrm 1 2))\[\033[m\] "
# then extended with model name, context-window usage, and the two rate-limit
# quotas the Claude app shows (5-hour and 7-day).
#
# Field names below were read off a real stdin payload (Claude Code 2.1.220),
# not guessed. Every segment degrades gracefully: a missing/null field drops
# that segment instead of printing "null" or breaking the line.
#
# Colors use NORMAL intensity (33/36/35/...), not dim (2;xx). The first version
# dimmed them on the theory that the status line is already rendered dimmed, but
# on this terminal the two dimmings stacked and the line was hard to read. Normal
# intensity also matches the source PS1, which used \e[33m / \e[1;36m.
# If it ever reads as too loud, dim ONLY the path (\033[2;33m) and leave the
# model/context segments at full intensity.

input=$(cat)

# Keep the last real payload on disk. The comment above says the field names
# were read off a real payload rather than guessed -- this is what makes that
# repeatable for the next person, instead of them having to re-derive it. It
# already paid for itself once: .rate_limits was found here, after an earlier
# revision had concluded from memory that no local source for it existed.
#
# Footgun: testing this script by piping a synthetic payload in ALSO overwrites
# the file, so a test run destroys the real sample until the next live render.
# Copy it aside first if you need to keep it.
printf '%s' "$input" > ~/.claude/.statusline-last-payload.json 2>/dev/null

q() { printf '%s' "$input" | jq -r "$1 // empty" 2>/dev/null; }

# ALL helper functions are defined here, above the first field read. bash resolves
# a function only if its definition has already executed, so a helper defined
# further down the file is simply "command not found" when an assignment near the
# top calls it -- and with the assignment inside $( ), that failure is silent: the
# variable just comes out empty and its whole segment vanishes. That is precisely
# how the ctx segment disappeared once already. Keep definitions above line ~40.

# Percentages arrive as FLOATS, not integers: a real payload carried
# five_hour.used_percentage = 7.000000000000001. That mattered twice.
#   1. Printed raw it rendered "5h 7.000000000000001%".
#   2. Worse, `[ "$v" -ge 85 ]` is an integer test -- bash errors on a float and
#      the error was swallowed by the 2>/dev/null on those tests, so EVERY float
#      percentage fell through to the green branch. A 90.5% quota rendered as
#      "room to spare". Silent, and only visible if you happen to be at >85%.
# Rounding once here and using the result for BOTH the text and the color keeps
# the two from ever disagreeing at a threshold boundary.
pct_int() {
  awk -v v="$1" 'BEGIN{ if (v == "") exit; printf "%d", v + 0.5 }'
}

cwd=$(q '.workspace.current_dir')
[ -z "$cwd" ] && cwd=$(q '.cwd')

# Collapse $HOME to ~ for DISPLAY ONLY, which is what the source PS1's \w did.
# This was printing the absolute path; on its own only slightly off, but once
# the usage segments below were added the line reached ~133 columns and started
# wrapping on a 120-column terminal. Shortening here is the cheapest 9 columns
# available and it moves toward the documented PS1 behaviour, not away from it.
#
# The tilde form MUST stay separate from $cwd: the git lookup below runs
# `cd "$cwd"`, and bash does not expand a tilde that arrives inside a variable,
# so folding it into $cwd silently killed the branch segment -- the line still
# rendered fine, just with no branch, which is exactly the kind of breakage
# that survives a glance.
cwd_disp=$cwd
case "$cwd_disp" in
  "$HOME") cwd_disp="~" ;;
  "$HOME"/*) cwd_disp="~${cwd_disp#"$HOME"}" ;;
esac

model=$(q '.model.display_name')
# Drop a trailing parenthetical: "Opus 5 (1M context)" -> "Opus 5". The window
# size is already shown by the context segment, so keeping it here is redundant.
# Names without a parenthetical ("Sonnet 5") pass through untouched.
model=${model% (*}
# Reasoning effort ("low".."max"). Field read off a real payload (2.1.322):
# .effort.level. Absent/null -> the model segment renders without it.
effort=$(q '.effort.level')
pct=$(pct_int "$(q '.context_window.used_percentage')")
tok=$(q '.context_window.total_input_tokens')
win=$(q '.context_window.context_window_size')

# --no-optional-locks: this runs on every render, and this repo has background
# systemd timers touching git. Never let the status line take a lock.
branch=$(cd "$cwd" 2>/dev/null && git --no-optional-locks branch 2>/dev/null \
         | grep '^\*' | colrm 1 2)

human() {  # 504062 -> 504k ; 1000000 -> 1.0M
  awk -v n="$1" 'BEGIN{
    if (n+0 >= 1000000) printf "%.1fM", n/1000000;
    else if (n+0 >= 1000) printf "%dk", n/1000;
    else printf "%d", n
  }'
}

out=""
[ -n "$cwd_disp" ] && out+=$(printf "\033[33m%s\033[0m" "$cwd_disp")
[ -n "$branch" ] && out+=$(printf "\033[36m(%s)\033[0m" "$branch")
# Effort rides in the model segment ("Opus 5.5·high"): it qualifies the model,
# and "·" instead of a space saves a column on a line already near 120.
if [ -n "$model" ]; then
  seg=$model
  [ -n "$effort" ] && seg="$seg·$effort"
  out+=$(printf " \033[35m%s\033[0m" "$seg")
fi

if [ -n "$pct" ]; then
  # Threshold color is a status signal, not decoration -- and it is always
  # paired with the number, so the meaning never rests on color alone.
  if   [ "$pct" -ge 85 ] 2>/dev/null; then c="31"   # red    -- compaction near
  elif [ "$pct" -ge 60 ] 2>/dev/null; then c="33"   # yellow -- watch it
  else                                     c="32"   # green  -- room to spare
  fi
  # Labelled "ctx". Without the label this segment sat immediately left of the
  # 5h quota wearing the SAME threshold green, and the two numeric groups read
  # as one blob -- "14% 5h 6%" -- so the context figure looked like it had been
  # dropped when it had not. Two adjacent segments may share a color scale only
  # if something else separates them; here it is the label plus the divider
  # emitted below.
  if [ -n "$tok" ] && [ -n "$win" ]; then
    out+=$(printf " \033[%smctx %s/%s %s%%\033[0m" \
           "$c" "$(human "$tok")" "$(human "$win")" "$pct")
  else
    out+=$(printf " \033[%smctx %s%%\033[0m" "$c" "$pct")
  fi
fi

# ---------------------------------------------------------------------------
# Rate limits: the same two quotas the Claude app shows.
#
#   .rate_limits.five_hour.used_percentage / .resets_at
#   .rate_limits.seven_day.used_percentage / .resets_at
#
# resets_at is unix epoch SECONDS (verified: 1785515400 -> 2026-08-01 01:30 KST,
# a plausible 5h boundary, and 1785621600 -> Sun 07:00, a plausible weekly one).
#
# An earlier revision of this file aggregated output tokens out of the transcript
# JSONL instead, on the stated belief that the real quota numbers were
# server-side with no local mirror. That was wrong -- they arrive in this very
# payload. The belief survived only because nothing was dumping the payload; the
# `.statusline-last-payload.json` write above is what falsified it. Keep that
# write: it is the cheapest guard against re-deriving a field list from memory.
#
# The two quotas are shown differently on purpose, because the useful question
# differs. For the 5h window it is "how long until this clears" -- a duration,
# because it is short enough to wait out. For the 7d window it is "when does
# this clear" -- a wall-clock date, because a 34-hour countdown is not something
# anyone reads as a duration.
fmt_left() {  # epoch -> "4h52m" / "47m" / "" when already past
  # Empty rather than "now": the caller appends " left", and "now left" reads
  # like a typo. A past reset also means the percentage is about to fall to 0,
  # so the number alone is the honest thing to show for that one render.
  awk -v t="$1" -v n="$(date +%s)" 'BEGIN{
    d = t - n;
    if (d <= 0) exit;
    h = int(d/3600); m = int((d%3600)/60);
    if (h > 0) printf "%dh%02dm", h, m; else printf "%dm", m
  }'
}

# Same thresholds as the context segment, so one glance reads the same way
# everywhere on the line. The percentage is always printed next to the color, so
# nothing depends on color alone.
lim_color() {
  if   [ "$1" -ge 85 ] 2>/dev/null; then printf 31   # red    -- nearly spent
  elif [ "$1" -ge 60 ] 2>/dev/null; then printf 33   # yellow -- watch it
  else                                   printf 32   # green  -- room to spare
  fi
}

h5_pct=$(pct_int "$(q '.rate_limits.five_hour.used_percentage')")
h5_rst=$(q '.rate_limits.five_hour.resets_at')
d7_pct=$(pct_int "$(q '.rate_limits.seven_day.used_percentage')")
d7_rst=$(q '.rate_limits.seven_day.resets_at')

# Divider between "this conversation" (ctx) and "this account" (the quotas).
# Gray, so it separates without competing with the numbers it separates. Only
# printed when a quota actually follows, so a payload without .rate_limits does
# not leave a dangling bar at the end of the line.
if [ -n "$h5_pct" ] || [ -n "$d7_pct" ]; then
  out+=$(printf " \033[90m│\033[0m")
fi

if [ -n "$h5_pct" ]; then
  seg="5h ${h5_pct}%"
  if [ -n "$h5_rst" ]; then
    left=$(fmt_left "$h5_rst")
    [ -n "$left" ] && seg="$seg $left left"
  fi
  out+=$(printf " \033[%sm%s\033[0m" "$(lim_color "$h5_pct")" "$seg")
fi

if [ -n "$d7_pct" ]; then
  seg="7d ${d7_pct}%"
  # %-m/%-d is a GNU date extension (no zero padding); it degrades to the padded
  # form elsewhere rather than failing, which is an acceptable loss.
  [ -n "$d7_rst" ] && seg="$seg $(date -d "@$d7_rst" '+%-m/%-d %H:%M' 2>/dev/null)"
  out+=$(printf " \033[%sm%s\033[0m" "$(lim_color "$d7_pct")" "$seg")
fi

printf '%s ' "$out"
