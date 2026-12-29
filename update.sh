#!/usr/bin/env bash
# Usage: ./update.sh /path/to/tf [map-name-pattern ...]   (no patterns: no maps)
set -euo pipefail

[[ $# -ge 1 ]] || { echo "Usage: $0 /path/to/tf [map pattern ...]" >&2; exit 1; }
command -v bzip2 >/dev/null || { echo "bzip2 is not installed" >&2; exit 1; }
tf=${1%/}; shift
patterns=("$@")
[[ ${#patterns[@]} -gt 0 ]] || echo "No map names given, so no maps will be uploaded."
# VSH maps that ship with TF2: players already have them.
stock=" vsh_distillery vsh_maul vsh_nucleus vsh_outburst vsh_skirmish vsh_tinyrock "

stage=""; tmp=""
trap 'rm -rf "$tmp" "$stage"' EXIT
if [[ -r "$tf/maps" && -x "$tf/maps" ]]; then
  tf=$(cd "$tf" && pwd)
else
  # AMP's files belong to another user: read them with sudo into a temporary copy.
  echo "Your login can't read $tf, so sudo will be used to copy from it."
  sudo -v
  sudo test -d "$tf/maps" || { echo "No maps folder found in: $tf" >&2; exit 1; }
  stage=$(mktemp -d "$HOME/.fastdl-stage.XXXXXX")
  want=(-path "$tf/custom/*" -o -path "$tf/materials/*" -o -path "$tf/models/*"
        -o -path "$tf/sound/*" -o -path "$tf/particles/*")
  for p in "${patterns[@]}"; do want+=(-o -path "$tf/maps/${p%.bsp}.bsp"); done
  sudo find "$tf" -type f ! -name '*.vpk' ! -name '*.cache' \( "${want[@]}" \) -printf '%P\0' \
    | sudo tar -C "$tf" --null -T - -cf - | tar -C "$stage" --no-same-permissions -xf -
  chmod -R u+rwX "$stage"
  tf=$stage
fi
cd "$(dirname "${BASH_SOURCE[0]}")"

max=$((100 * 1024 * 1024))   # GitHub's per-file limit
tmp=$(mktemp)
added=0; skipped=0

add() {   # add <content root> <relative path>
  local src="$1/$2" dest="$2.bz2"
  if [[ -f "$dest" ]] && bzip2 -dc "$dest" 2>/dev/null | cmp -s - "$src"; then return 0; fi
  bzip2 -9 -c "$src" > "$tmp"
  if (( $(stat -c %s "$tmp") > max )); then
    echo "SKIPPED (over 100 MiB compressed): $2" >&2; skipped=$((skipped + 1)); return 0
  fi
  [[ "$2" == "${2,,}" ]] || echo "Note: uppercase letters in path: $2"
  mkdir -p "$(dirname "$dest")"
  cp "$tmp" "$dest"; chmod 644 "$dest"
  echo "Added: $dest"; added=$((added + 1))
}

# tf/ goes last so its copy wins if a file is in both places.
for root in "$tf"/custom/*/ "$tf"; do
  root=${root%/}; [[ -d "$root" ]] || continue
  for p in "${patterns[@]}"; do
    [[ -d "$root/maps" ]] || break
    while IFS= read -r -d '' f; do
      name=$(basename "$f" .bsp)
      if [[ "$stock" == *" $name "* ]]; then echo "Ignored stock map: $name"; continue; fi
      add "$root" "${f#"$root"/}"
    done < <(find "$root/maps" -maxdepth 1 -type f -name "${p%.bsp}.bsp" -print0)
  done
  for d in materials models sound particles; do
    [[ -d "$root/$d" ]] || continue
    while IFS= read -r -d '' f; do add "$root" "${f#"$root"/}"
    done < <(find "$root/$d" -type f \( -name '*.vmt' -o -name '*.vtf' -o -name '*.mdl' \
      -o -name '*.vvd' -o -name '*.vtx' -o -name '*.phy' -o -name '*.wav' \
      -o -name '*.mp3' -o -name '*.pcf' \) -print0)
  done
done

total=$(du -sm --exclude=.git . | cut -f1)
echo "$added added or updated, $skipped skipped, ${total} MB in total"
(( total < 1000 )) || { echo "Stopped: GitHub Pages sites can't be over 1 GB. Nothing committed." >&2; exit 1; }

for d in maps materials models sound particles; do [[ ! -d $d ]] || git add -- "$d"; done
if git diff --cached --quiet; then echo "Nothing new to commit."
else git commit -qm "Update FastDL content"; fi
[[ -n "${NO_PUSH:-}" ]] || git push -u origin HEAD
