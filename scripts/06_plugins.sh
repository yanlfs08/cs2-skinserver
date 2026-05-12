#!/usr/bin/env bash
source "$(dirname "$0")/colors.sh"
ADDONS_DIR="$CS2_DIR/game/csgo/addons"
CSS_DIR="$ADDONS_DIR/counterstrikesharp"
CFG_PLUGINS="$CSS_DIR/configs/plugins"

gh_download_plugin "NickFox007/AnyBaseLibCS2"     "AnyBaseLibCS2"  "AnyBase"
gh_download_plugin "NickFox007/PlayerSettingsCS2" "PlayerSettings" "PlayerSettings"
gh_download_plugin "NickFox007/MenuManagerCS2"    "MenuManagerCS2" "MenuManager"

info "Baixando WeaponPaints..."
WP_R=$(curl -s "https://api.github.com/repos/Nereziel/cs2-WeaponPaints/releases/latest")
WP_V=$(echo "$WP_R" | grep -o '"tag_name": *"[^"]*"' | cut -d'"' -f4)
WP_U=$(echo "$WP_R" | grep -o '"browser_download_url": *"[^"]*\.zip[^"]*"' | head -1 | cut -d'"' -f4)
TMP=$(mktemp -d)
wget -q "$WP_U" -O "$TMP/wp.zip"
unzip -q -o "$TMP/wp.zip" -d "$TMP/out/"
[[ -d "$TMP/out/addons" ]] && cp -r "$TMP/out/addons/." "$ADDONS_DIR/"
WP_GD=$(find "$TMP/out" -name "weaponpaints.json" 2>/dev/null | head -1)
[[ -n "$WP_GD" ]] && cp "$WP_GD" "$CSS_DIR/gamedata/" && ok "weaponpaints.json → gamedata/"
rm -rf "$TMP"
ok "WeaponPaints $WP_V instalado"

mkdir -p "$CFG_PLUGINS/WeaponPaints"
cat > "$CFG_PLUGINS/WeaponPaints/WeaponPaints.json" << EOF
{
  "Version": 4,
  "DatabaseHost": "127.0.0.1",
  "DatabasePort": 3306,
  "DatabaseUser": "${MYSQL_USER}",
  "DatabasePassword": "${MYSQL_USER_PASS}",
  "DatabaseName": "${MYSQL_DB}",
  "CmdRefreshCooldownSeconds": 30,
  "Prefix": "[WeaponPaints]",
  "Website": "${SITE_URL}",
  "Messages": {
    "WebsiteMessageCommand": "🎨 Configure suas skins em: {WEBSITE} | Use !wp para sincronizar.",
    "SynchronizeMessageCommand": "",
    "KnifeMessageCommand": "",
    "CooldownRefreshCommand": "Aguarde antes de sincronizar novamente."
  },
  "Additional": {
    "SkinEnabled": true,
    "KnifeEnabled": true,
    "GloveEnabled": true,
    "MusicEnabled": false,
    "AgentEnabled": true,
    "PinsEnabled": false,
    "CommandWpEnabled": true,
    "CommandKillEnabled": false
  }
}
EOF
ok "WeaponPaints.json configurado"

gh_download_plugin "K4ryuu/CS2_SimpleRanks"        "K4-SimpleRank"  "K4-SimpleRank"
gh_download_plugin "schwarper/CS2MenuManager"       "CS2MenuManager" ""
gh_download_plugin "Salvatore-Als/cs2-fake-rcon"    "FakeRCON"       "fake-rcon"

mkdir -p "$CFG_PLUGINS/FakeRcon"
cat > "$CFG_PLUGINS/FakeRcon/FakeRcon.json" << EOF
{"rcon_password":"${RCON_PASSWORD}","rcon_port":27020}
EOF

[[ ! -f "$CSS_DIR/configs/admins.json" ]] && echo '{}' > "$CSS_DIR/configs/admins.json"
ok "Todos os plugins instalados"
