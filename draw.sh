#!/usr/bin/env bash
# Draws the chart with @chartpng/render and, when asked, commits it. Every input arrives as an
# INPUT_* environment variable (see action.yml). CHARTPNG_RENDER_BIN runs a local build of the CLI
# instead of the npm package, for tests.
set -euo pipefail

fail() { echo "::error::$1" >&2; exit 1; }

[ -n "${INPUT_OUTPUT:-}" ] || fail 'output is required: the path of the PNG to write.'
if [ -n "${INPUT_TABLE:-}" ] && [ -n "${INPUT_CONFIG:-}" ]; then fail 'Give table or config, not both.'; fi
if [ -z "${INPUT_TABLE:-}" ] && [ -z "${INPUT_CONFIG:-}" ]; then fail 'Give table (a CSV file) or config (a Chart.js config file).'; fi

args=()
if [ -n "${INPUT_TABLE:-}" ]; then
  [ -f "$INPUT_TABLE" ] || fail "table: no file at $INPUT_TABLE"
  args+=("$INPUT_TABLE" --table "${INPUT_TYPE:-bar}")
  [ -n "${INPUT_TITLE:-}" ] && args+=(--title "$INPUT_TITLE")
  [ -n "${INPUT_LAST:-}" ] && args+=(--last "$INPUT_LAST")
else
  [ -f "$INPUT_CONFIG" ] || fail "config: no file at $INPUT_CONFIG"
  args+=("$INPUT_CONFIG")
fi
[ -n "${INPUT_WIDTH:-}" ] && args+=(--width "$INPUT_WIDTH")
[ -n "${INPUT_HEIGHT:-}" ] && args+=(--height "$INPUT_HEIGHT")
[ -n "${INPUT_DPR:-}" ] && args+=(--dpr "$INPUT_DPR")
[ -n "${INPUT_THEME:-}" ] && args+=(--theme "$INPUT_THEME")
[ -n "${INPUT_PALETTE:-}" ] && args+=(--palette "$INPUT_PALETTE")
[ -n "${INPUT_PRESET:-}" ] && args+=(--preset "$INPUT_PRESET")
[ -n "${INPUT_BACKGROUND:-}" ] && args+=(--bkg "$INPUT_BACKGROUND")

draw() {
  if [ -n "${CHARTPNG_RENDER_BIN:-}" ]; then node "$CHARTPNG_RENDER_BIN" "$@"
  else npx --yes --package="@chartpng/render@${INPUT_VERSION:-0.1.4}" -- chartpng-render "$@"; fi
}
mkdir -p "$(dirname "$INPUT_OUTPUT")"
alt="$(draw "${args[@]}" -o "$INPUT_OUTPUT")" || fail 'The chart could not be drawn; the reason is above.'

out="${GITHUB_OUTPUT:-/dev/null}"
{
  echo "path=$INPUT_OUTPUT"
  echo "alt=$(printf '%s' "$alt" | tr '\n' ' ')"
} >> "$out"

paths=("$INPUT_OUTPUT")
while IFS= read -r line; do
  line="${line#"${line%%[![:space:]]*}"}"; line="${line%"${line##*[![:space:]]}"}"
  if [ -n "$line" ]; then paths+=("$line"); fi
done <<< "${INPUT_ADD_PATHS:-}"

# git status does not list an ignored file, so an ignored output cannot be compared: it counts as
# changed, and it cannot be committed.
changed=false
if git check-ignore -q -- "$INPUT_OUTPUT"; then
  [ "${INPUT_COMMIT:-true}" = 'true' ] && fail "output $INPUT_OUTPUT is ignored by .gitignore, so it cannot be committed. Set commit: 'false' or write it elsewhere."
  changed=true
elif [ -n "$(git status --porcelain -- "${paths[@]}")" ]; then changed=true; fi
echo "changed=$changed" >> "$out"
echo "Drew $INPUT_OUTPUT (changed: $changed)"

if [ "${INPUT_COMMIT:-true}" = 'true' ] && [ "$changed" = 'true' ]; then
  git config user.name 'github-actions[bot]'
  git config user.email '41898282+github-actions[bot]@users.noreply.github.com'
  git add -- "${paths[@]}"
  git commit -m "${INPUT_COMMIT_MESSAGE:-Update chart}" -- "${paths[@]}"
  # Another job may have pushed since checkout: rebase once and try again.
  git push || { git pull --rebase && git push; }
fi
