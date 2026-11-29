#!/bin/sh
input=$(cat)

ESC=$(printf '\033')
R="${ESC}[0m"
DIM="${ESC}[2m"
BLU="${ESC}[34m"
YEL="${ESC}[33m"
GRN="${ESC}[32m"
CYN="${ESC}[36m"
BBL="${ESC}[94m"

SEP="${DIM}|${R}"

parsed=$(printf '%s' "$input" | jq -r '
  def pct: if . == null then "" else (. + 0.5 | floor | tostring) end;
  (.model.display_name // ""),
  (.effort.level // ""),
  (.workspace.current_dir // .cwd // ""),
  (.context_window.used_percentage | pct),
  (.rate_limits.five_hour.used_percentage | pct),
  (.rate_limits.five_hour.resets_at // "" | tostring),
  (.rate_limits.seven_day.used_percentage | pct),
  (.rate_limits.seven_day.resets_at // "" | tostring),
  (.prompt_cache.hit_ratio | if . == null then "" else (. * 100 + 0.5 | floor | tostring) end),
  (.prompt_cache.expires_at // "" | tostring),
  (.cost.total_cost_usd // 0 | tostring)
' | tr -d "$(printf '\r')")

{
  read -r model
  read -r effort
  read -r cwd
  read -r ctx
  read -r h5;  read -r h5r
  read -r d7;  read -r d7r
  read -r hitr
  read -r hitx
  read -r cost
} <<INNER
$parsed
INNER

model=$(printf '%s' "$model" | sed 's/^Claude //')

fmt_k() { awk "BEGIN{n=$1+0;if(n>=1000)printf\"%.1fk\",n/1000;else printf\"%d\",n}"; }

# resets_at (epoch seconds) -> countdown string
fmt_eta() {
  [ -z "$1" ] && return
  d=$(( $1 - $(date +%s) ))
  [ "$d" -le 0 ] && return
  if [ "$d" -ge 86400 ]; then printf '%dd%dh' $((d/86400)) $(((d%86400)/3600))
  elif [ "$d" -ge 3600 ]; then printf '%dh%dm' $((d/3600)) $(((d%3600)/60))
  elif [ "$d" -ge 60 ]; then printf '%dm' $((d/60))
  else printf '<1m'; fi
}

parts=""
add() { [ -z "$parts" ] && parts="$1" || parts="${parts}${SEP}$1"; }

# One fixed color per segment
[ -n "$ctx" ] && add "${GRN}ctx:${ctx}%${R}"

# 5h first; parentheses hold the 5h countdown, then 7d usage
if [ -n "$h5" ]; then
  inner=""
  iadd() { [ -z "$inner" ] && inner="$1" || inner="${inner}${DIM},${R}$1"; }
  eta=$(fmt_eta "$h5r")
  [ -n "$eta" ] && iadd "${DIM}${eta}${R}"
  [ -n "$d7" ] && iadd "${DIM}${d7}%${R}"
  seg="${YEL}5h:${h5}%${R}"
  [ -n "$inner" ] && seg="${seg}${DIM}(${R}${inner}${DIM})${R}"
  add "$seg"
elif [ -n "$d7" ]; then
  eta=$(fmt_eta "$d7r")
  [ -n "$eta" ] && eta="${DIM}(${eta})${R}"
  add "${YEL}7d:${d7}%${R}${eta}"
fi

if [ -n "$hitr" ]; then
  seg="${BLU}hit:${hitr}%${R}"
  if [ -n "$hitx" ]; then
    eta=$(fmt_eta "$hitx"); [ -z "$eta" ] && eta="cold"
    seg="${seg}${DIM}(${eta})${R}"
  fi
  add "$seg"
fi

if [ -n "$cost" ] && [ "$cost" != "0" ]; then
  # Assign first: bash 3.2 (macOS /bin/sh) brace-expands {…,…} inside "$(…)" in a command argument
  cost_str=$(awk -v c="$cost" 'BEGIN{printf "$%.2f", c+0}')
  add "${DIM}${cost_str}${R}"
fi

if [ -n "$cwd" ]; then
  case "$cwd" in "$HOME"|"$HOME"/*) cwd="~${cwd#"$HOME"}" ;; esac
  # Longer paths keep only the last two directories; "…/" marks the trimmed prefix
  # Paths up to 40 characters are shown in full
  cwd=$(printf '%s' "$cwd" | awk -F/ '{n=NF; if(length($0)>40 && n>3) printf "…/%s/%s",$(n-1),$n; else printf "%s",$0}')
  pathseg="${BBL}${cwd}${R}"
fi

out=""
if [ -n "$model" ]; then
  [ -n "$effort" ] && tag="${model}·${effort}" || tag="$model"
  out="${CYN}[${tag}]${R}"
fi
[ -n "$parts" ] && out="${out:+$out }${parts}"
[ -n "$pathseg" ] && out="${out:+$out  }${pathseg}"
printf '%s' "$out"
