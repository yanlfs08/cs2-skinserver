#!/usr/bin/env bash
source "$(dirname "$0")/colors.sh"
STEAM_DIR="$HOME/steamcmd"
[[ -f "$STEAM_DIR/steamcmd.sh" ]] && { ok "SteamCMD já instalado"; exit 0; }
info "Instalando SteamCMD..."
mkdir -p "$STEAM_DIR" && cd "$STEAM_DIR"
wget -q https://steamcdn-a.akamaihd.net/client/installer/steamcmd_linux.tar.gz
tar -xzf steamcmd_linux.tar.gz && rm steamcmd_linux.tar.gz
"$STEAM_DIR/steamcmd.sh" +quit >/dev/null 2>&1 || true
ok "SteamCMD instalado"
