#!/usr/bin/env bash
source "$(dirname "$0")/colors.sh"
info "Detectando Metamod:Source..."
MMS_FILE=$(curl -s "https://mms.alliedmods.net/mmsdrop/2.0/" | grep -oP 'mmsource-2\.[0-9.]+-git[0-9]+-linux\.tar\.gz' | sort -V | tail -1)
[[ -z "$MMS_FILE" ]] && MMS_FILE="mmsource-2.0.0-git1313-linux.tar.gz"
info "Baixando $MMS_FILE..."
TMP=$(mktemp -d)
wget -q "https://mms.alliedmods.net/mmsdrop/2.0/$MMS_FILE" -O "$TMP/metamod.tar.gz"
tar -xzf "$TMP/metamod.tar.gz" -C "$CS2_DIR/game/csgo/" && rm -rf "$TMP"
GAMEINFO="$CS2_DIR/game/csgo/gameinfo.gi"
if [[ -f "$GAMEINFO" ]] && ! grep -q "metamod" "$GAMEINFO"; then
  sed -i '/Game_LowViolence/a\\t\t\tGame\tcsgo/addons/metamod' "$GAMEINFO"
fi
ok "Metamod:Source instalado"
