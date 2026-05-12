#!/usr/bin/env bash
source "$(dirname "$0")/colors.sh"
info "Baixando CS2 Dedicated Server (~30 GB)..."
mkdir -p "$CS2_DIR"
"$HOME/steamcmd/steamcmd.sh" +force_install_dir "$CS2_DIR" +login anonymous +app_update 730 validate +quit
mkdir -p "$CS2_DIR/game/csgo/addons" "$CS2_DIR/game/csgo/cfg"
ok "CS2 instalado em $CS2_DIR"
