#!/usr/bin/env bash
# Antigravity CLI (agy) status line: model, context used, and 5-hour and weekly
# quota usage with reset times.
# agy pipes session state JSON on stdin.
# Example: Gemini 4 Neon (High) │ ctx 37% │ 5h 23% ↻ 14:30 │ week 41% ↻ Mon 09:00

input=$(cat)

# Format a unix timestamp; GNU date (Linux) and BSD date (macOS) differ.
fmt() {
  date -d "@$1" "+$2" 2>/dev/null || date -r "$1" "+$2"
}

# Green below 50%, yellow below 80%, red above.
color() {
  if   (( $1 >= 80 )); then printf '\033[31m'
  elif (( $1 >= 50 )); then printf '\033[33m'
  else                      printf '\033[32m'
  fi
}

format_window() {  # label, used_pct, reset_epoch, date_fmt
  local label=$1 pct=$2 reset=$3 dfmt=$4
  [[ -n $pct ]] || return
  if [[ -n $reset && $reset -gt 0 ]]; then
    printf '%s %s%s%%\033[0m \033[2m↻ %s\033[0m' "$label" "$(color "$pct")" "$pct" "$(fmt "$reset" "$dfmt")"
  else
    printf '%s %s%s%%\033[0m' "$label" "$(color "$pct")" "$pct"
  fi
}

# Parse model, context window, and active model family's 5h/weekly quota in one jq pass.
{
  IFS= read -r model
  IFS= read -r ctx
  IFS= read -r five_pct
  IFS= read -r five_reset
  IFS= read -r week_pct
  IFS= read -r week_reset
} < <(
  jq -r '
    def reset_epoch:
      (try ((.reset_time // "" | select(length > 0) | sub("\\.[0-9]+"; "") | fromdateiso8601) | select(. > 0)) catch null)
      // (if (.reset_in_seconds // 0) > 0 then ((now + .reset_in_seconds) | floor) else null end);

    def used_pct:
      (((1 - .remaining_fraction) * 100) | round | if . < 0 then 0 elif . > 100 then 100 else . end);

    def pick($entries; $pref; $kind):
      if $kind == "5h" then
        ($entries | map(select(.key == "\($pref)-5h")) | first)
        // ($entries | map(select(.key | test("^\($pref).*(5h|five|hour)"; "i"))) | first)
        // ($entries | map(select((.key | test("^\($pref)"; "i")) and ((.key | test("week|7d"; "i")) | not) and ((.value.reset_in_seconds // 999999) <= 21600))) | first)
        // ($entries | map(select(.key | test("(5h|five|hour)"; "i"))) | first)
        // ($entries | map(select(((.key | test("week|7d"; "i")) | not) and ((.value.reset_in_seconds // 999999) <= 21600))) | first)
      else
        ($entries | map(select(.key == "\($pref)-weekly")) | first)
        // ($entries | map(select(.key | test("^\($pref).*(week|7d)"; "i"))) | first)
        // ($entries | map(select((.key | test("^\($pref)"; "i")) and ((.value.reset_in_seconds // 0) > 21600))) | first)
        // ($entries | map(select(.key | test("(week|7d)"; "i"))) | first)
        // ($entries | map(select((.value.reset_in_seconds // 0) > 21600)) | first)
      end;

    ((.model.display_name // .model.id // "") | ascii_downcase) as $m
    | (if ($m | test("claude|gpt|openai|anthropic")) then "3p" else "gemini" end) as $pref
    | (.quota // {} | to_entries | map(select(.value != null and (.value.disabled != true) and (.value.remaining_fraction != null)))) as $entries
    | (pick($entries; $pref; "5h") | .value) as $five
    | (pick($entries; $pref; "weekly") | .value) as $week
    | (
        (.model.display_name // .model.id // ""),
        (if .context_window.used_percentage != null then (.context_window.used_percentage | floor | tostring) else "" end),
        (if $five != null then ($five | used_pct | tostring) else "" end),
        (if $five != null then ($five | reset_epoch // "" | tostring) else "" end),
        (if $week != null then ($week | used_pct | tostring) else "" end),
        (if $week != null then ($week | reset_epoch // "" | tostring) else "" end)
      )
  ' <<<"$input" 2>/dev/null
)

sep=$'\033[2m │ \033[0m'
parts=()

[[ -n $model ]] && parts+=("$model")
[[ -n $ctx ]]   && parts+=("ctx $(color "$ctx")$ctx%"$'\033[0m')

five=$(format_window 5h "$five_pct" "$five_reset" '%H:%M')
[[ -n $five ]] && parts+=("$five")

week=$(format_window week "$week_pct" "$week_reset" '%a %H:%M')
[[ -n $week ]] && parts+=("$week")

out=""
for p in "${parts[@]}"; do out+="${out:+$sep}$p"; done
printf '%s' "$out"
