#!/usr/bin/env bash

set -euo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/../lib/common.sh"

FONT_DIR="$HOME/.local/share/fonts/JetBrainsMono"
ZERO_DIR="$HOME/.local/share/fonts/JetBrainsMonoZero"

# Test the files, not fc-list: the Zero family below matches the same name.
if [ -f "$FONT_DIR/JetBrainsMonoNerdFont-Regular.ttf" ]; then
    skip "JetBrainsMono Nerd Font already installed"
else
    # A temp dir rather than the cwd: this used to drop a 30 MB zip wherever the
    # caller happened to be, and leave it behind on a partial failure.
    tmp="$(mktemp -d)"
    trap 'rm -rf "$tmp"' EXIT

    wget -qO "$tmp/JetBrainsMono.zip" \
        https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.zip
    mkdir -p "$FONT_DIR"
    unzip -qo "$tmp/JetBrainsMono.zip" -d "$FONT_DIR"
fi

# The same font with a slashed zero, used by Alacritty, VSCodium and GNOME. Always
# rebuilt: it takes a few seconds and then follows any update of the original.
# /usr/bin/python3 because fontTools is Debian's; `python3` may be uv's.
apt_install python3-fonttools
/usr/bin/python3 -I "$DEBREADY_ROOT/install/font_slashed_zero.py" "$FONT_DIR" "$ZERO_DIR"

fc-cache -f >/dev/null
