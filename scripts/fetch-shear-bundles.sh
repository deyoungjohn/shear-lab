#!/usr/bin/env bash
set -euo pipefail

DOWNLOADS_DIR="${DOWNLOADS_DIR:-/mnt/c/users/dell/downloads}"
LAB_DIR="${LAB_DIR:-$HOME/Projects/shear-lab}"
SHEAR_DIR="${SHEAR_DIR:-$HOME/Projects/shear-lab/shear}"
STATE_FILE="${STATE_FILE:-$HOME/.shear-applied-bundles.tsv}"

LAB_BUNDLES="$LAB_DIR/bundles"
SHEAR_BUNDLES="$SHEAR_DIR/bundles"
WORKTREE_ROOT="$LAB_DIR/worktrees"

mkdir -p "$LAB_BUNDLES" "$SHEAR_BUNDLES" "$LAB_BUNDLES/applied" "$SHEAR_BUNDLES/applied" "$WORKTREE_ROOT"
touch "$STATE_FILE"

ensure_exclude() {
  local repo="$1"
  local pattern="$2"
  local exclude_file="$repo/.git/info/exclude"
  if [ -d "$repo/.git" ]; then
    mkdir -p "$(dirname "$exclude_file")"
    touch "$exclude_file"
    grep -qxF "$pattern" "$exclude_file" || echo "$pattern" >> "$exclude_file"
  fi
}

# Keep bundles/, worktrees/, and nested code repo invisible to git status
ensure_exclude "$LAB_DIR" "bundles/"
ensure_exclude "$LAB_DIR" "worktrees/"
ensure_exclude "$LAB_DIR" "$(basename "$SHEAR_DIR")/"
ensure_exclude "$SHEAR_DIR" "bundles/"

hash_file() {
  sha256sum "$1" | awk '{print $1}'
}

is_applied() {
  local sha="$1"
  awk -F'\t' -v h="$sha" '$1 == h { found=1 } END { exit !found }' "$STATE_FILE"
}

unpack_and_dedupe() {
  local src_file="$1"
  local dest_dir="$2"
  local label="$3"
  local tmp_dir
  tmp_dir="$(mktemp -d)"

  if [[ "${src_file,,}" == *.zip ]]; then
    if command -v unzip >/dev/null 2>&1; then
      unzip -o -j "$src_file" -d "$tmp_dir" >/dev/null
    else
      python3 -c '
import sys, zipfile, os
zpath, outdir = sys.argv[1], sys.argv[2]
with zipfile.ZipFile(zpath) as zf:
    for m in zf.infolist():
        if m.is_dir(): continue
        target = os.path.join(outdir, os.path.basename(m.filename))
        with zf.open(m) as src, open(target, "wb") as dst:
            dst.write(src.read())
' "$src_file" "$tmp_dir"
    fi
    rm -f "$src_file"
  else
    mv "$src_file" "$tmp_dir/$(basename "$src_file")"
  fi

  local b
  for b in "$tmp_dir"/*.bundle; do
    [ -e "$b" ] || continue
    local bname sha
    bname="$(basename "$b")"
    sha="$(hash_file "$b")"
    if is_applied "$sha"; then
      echo "[$label] Skipping already-applied bundle: $bname (${sha:0:12})"
      mv -f "$b" "$dest_dir/applied/$bname"
    else
      local target="$dest_dir/$bname"
      if [ -f "$target" ] && [ "$(hash_file "$target")" != "$sha" ]; then
        target="$dest_dir/${bname%.bundle}-${sha:0:8}.bundle"
      fi
      mv -f "$b" "$target"
      echo "[$label] Queued new bundle: $(basename "$target") (${sha:0:12})"
    fi
  done

  rm -rf "$tmp_dir"
}

if [ ! -d "$DOWNLOADS_DIR" ]; then
  echo "Downloads directory not found: $DOWNLOADS_DIR" >&2
  exit 1
fi

shopt -s nullglob nocaseglob
found=0

# 1. Match lab bundles FIRST so they never fall into the main repo glob
for f in "$DOWNLOADS_DIR"/shear-lab*.bundle "$DOWNLOADS_DIR"/shear-lab*.bundle*.zip; do
  [ -f "$f" ] || continue
  echo "[lab] Fetching $(basename "$f")"
  unpack_and_dedupe "$f" "$LAB_BUNDLES" "lab"
  found=$((found + 1))
done

# 2. Match main code repo bundles (excluding lab bundles)
for f in "$DOWNLOADS_DIR"/shear-*.bundle "$DOWNLOADS_DIR"/shear-*.bundle*.zip "$DOWNLOADS_DIR"/shear.bundle "$DOWNLOADS_DIR"/shear.bundle*.zip; do
  [ -f "$f" ] || continue
  base="$(basename "$f")"
  [[ "${base,,}" == shear-lab* ]] && continue
  echo "[shear] Fetching $base"
  unpack_and_dedupe "$f" "$SHEAR_BUNDLES" "shear"
  found=$((found + 1))
done

shopt -u nullglob nocaseglob

if [ "$found" -eq 0 ]; then
  echo "No shear bundles found in $DOWNLOADS_DIR."
fi

echo ""
echo "Pending bundles:"
echo "  shear-lab: $(ls -1 "$LAB_BUNDLES"/*.bundle 2>/dev/null | xargs -r -n1 basename | tr '\n' ' ' || echo '(none)')"
echo "  shear:     $(ls -1 "$SHEAR_BUNDLES"/*.bundle 2>/dev/null | xargs -r -n1 basename | tr '\n' ' ' || echo '(none)')"
