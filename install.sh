#!/bin/bash
# Copy this checkout into the Omarchy user theme directory and apply it.
# Re-run after editing; `omarchy theme set` re-reads the files.
set -euo pipefail

src="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
dest="$HOME/.config/omarchy/themes/spacex"

# A loops/ directory would make the engine loop forever; these play once.
rm -rf "$dest/backgrounds/loops"
mkdir -p "$dest/backgrounds/intros"
cp "$src/colors.toml" "$src/README.md" "$dest/"
cp "$src/backgrounds/"*.jpg "$dest/backgrounds/"
cp "$src/backgrounds/intros/"*.mp4 "$dest/backgrounds/intros/"
cp "$src/preview.png" "$dest/" 2>/dev/null || true

echo "Installed to $dest"
if [[ "${1:-}" == "--apply" ]]; then
  omarchy theme set spacex
fi
