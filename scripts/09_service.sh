#!/usr/bin/env bash
source "$(dirname "$0")/colors.sh"
cat > "$CS2_DIR/start.sh" << EOF
#!/usr/bin/env bash
screen -list 2>/dev/null | grep -q "cs2server" && echo "⚠ Já rodando: screen -r cs2server" && exit 0
echo "🎮 Iniciando CS2..."
screen -dmS cs2server "$CS2_DIR/game/bin/linuxsteamrt64/cs2" -dedicated -console -usercon \\
  +sv_setsteamaccount "${GSLT_TOKEN}" +map ${DEFAULT_MAP} +maxplayers ${MAX_PLAYERS} \\
  +game_type 0 +game_mode 1 +exec server.cfg
echo "✔ CS2 iniciado | Console: screen -r cs2server | Sair sem parar: Ctrl+A D"
EOF
cat > "$CS2_DIR/stop.sh" << 'EOF'
#!/usr/bin/env bash
screen -list 2>/dev/null | grep -q "cs2server" && screen -S cs2server -X stuff "quit\n" && sleep 3 && screen -S cs2server -X quit 2>/dev/null; echo "✔ CS2 parado"
EOF
cat > "$CS2_DIR/update.sh" << EOF
#!/usr/bin/env bash
bash "$CS2_DIR/stop.sh"
"$HOME/steamcmd/steamcmd.sh" +force_install_dir "$CS2_DIR" +login anonymous +app_update 730 +quit
bash "$CS2_DIR/start.sh"
EOF
chmod +x "$CS2_DIR/start.sh" "$CS2_DIR/stop.sh" "$CS2_DIR/update.sh"
ok "Scripts start/stop/update criados em $CS2_DIR"
info "Iniciando CS2 Server..."
bash "$CS2_DIR/start.sh"
