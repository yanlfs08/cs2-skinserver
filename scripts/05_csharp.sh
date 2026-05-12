#!/usr/bin/env bash
source "$(dirname "$0")/colors.sh"
info "Detectando CounterStrikeSharp..."
RELEASE=$(curl -s "https://api.github.com/repos/roflmuffin/CounterStrikeSharp/releases/latest")
VERSION=$(echo "$RELEASE" | grep -o '"tag_name": *"[^"]*"' | cut -d'"' -f4)
DL_URL=$(echo "$RELEASE" | grep -o '"browser_download_url": *"[^"]*with-runtime[^"]*linux[^"]*"' | head -1 | cut -d'"' -f4)
[[ -z "$DL_URL" ]] && err "Não encontrou CSS# — verifique github.com/roflmuffin/CounterStrikeSharp/releases"
info "Baixando CSS# $VERSION..."
TMP=$(mktemp -d)
wget -q "$DL_URL" -O "$TMP/cssarp.zip"
unzip -q -o "$TMP/cssarp.zip" -d "$TMP/out/"
cp -r "$TMP/out/addons/." "$CS2_DIR/game/csgo/addons/" && rm -rf "$TMP"
CSS_DIR="$CS2_DIR/game/csgo/addons/counterstrikesharp"
mkdir -p "$CSS_DIR/configs/plugins" "$CSS_DIR/gamedata" "$CSS_DIR/plugins"
cat > "$CSS_DIR/configs/core.json" << 'CORE'
{"PublicChatTrigger":["!"],"SilentChatTrigger":["/"],"FollowCS2ServerGuidelines":false}
CORE
ok "CounterStrikeSharp $VERSION instalado (FollowCS2ServerGuidelines: false)"
