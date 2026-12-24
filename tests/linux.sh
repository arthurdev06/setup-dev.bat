#!/usr/bin/env bash
set -eu
AQUI="$(cd "$(dirname "$0")/.." && pwd)"
# shellcheck source=lib/linux.sh
source "$AQUI/lib/linux.sh"
HOME="$(mktemp -d)"
export HOME
trap 'rm -rf "$HOME"' EXIT
unset XDG_CONFIG_HOME XDG_DATA_HOME XDG_STATE_HOME XDG_CACHE_HOME
conf="$HOME/.config/nvim"
mkdir -p "$conf" "$HOME/.local/share/nvim"
touch "$conf/antigo" "$HOME/.local/share/nvim/antigo"
copiar_neovim
test -f "$conf".bak-*/antigo
test -f "$HOME"/.local/share/nvim.bak-*/antigo
test -f "$conf/.setup-dev"
echo personalizado >"$conf/lua/plugins/meus.lua"
copiar_neovim
grep -qx personalizado "$conf/lua/plugins/meus.lua"
if AQUI="$HOME" copiar_neovim; then exit 1; fi
grep -qx personalizado "$conf/lua/plugins/meus.lua"
