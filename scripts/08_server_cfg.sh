#!/usr/bin/env bash
source "$(dirname "$0")/colors.sh"
cat > "$CS2_DIR/game/csgo/cfg/server.cfg" << EOF
hostname        "${SERVER_NAME}"
sv_password     ""
rcon_password   "${RCON_PASSWORD}"
sv_lan          0
sv_region       3
mp_maxrounds    30
mp_round_restart_delay 5
mp_freezetime   3
mp_buy_anywhere 1
mp_buytime      999
mp_limitteams   0
mp_autoteambalance 0
sv_cheats       0
EOF
ok "server.cfg criado"
