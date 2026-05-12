#!/usr/bin/env bash
# ╔══════════════════════════════════════════════════════════════════════════╗
# ║            CS2 Skin Server — Setup Automatizado v1.0                   ║
# ╚══════════════════════════════════════════════════════════════════════════╝
set -euo pipefail
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$REPO_DIR/scripts/colors.sh"

[[ $EUID -eq 0 ]] && err "Não rode como root. Use um usuário comum com sudo."

clear
echo -e "${BOLD}${CYAN}"
cat << 'BANNER'
   ██████╗███████╗██████╗     ███████╗██╗  ██╗██╗███╗   ██╗
  ██╔════╝██╔════╝╚════██╗    ██╔════╝██║ ██╔╝██║████╗  ██║
  ██║     ███████╗ █████╔╝    ███████╗█████╔╝ ██║██╔██╗ ██║
  ██║     ╚════██║ ╚═══██╗    ╚════██║██╔═██╗ ██║██║╚██╗██║
  ╚██████╗███████║██████╔╝    ███████║██║  ██╗██║██║ ╚████║
   ╚═════╝╚══════╝╚═════╝     ╚══════╝╚═╝  ╚═╝╚═╝╚═╝  ╚═══╝
            SERVER + SKIN CONFIGURATOR — Setup Wizard
BANNER
echo -e "${NC}"
echo -e "  Instala: CS2 Server • Metamod • CounterStrikeSharp • WeaponPaints"
echo -e "           K4-SimpleRank • CS2MenuManager • FakeRCON • Site de Skins"
echo -e "\n  ${YELLOW}Requisitos: Ubuntu 22.04 LTS | ~35 GB livres | sudo configurado${NC}\n"
read -rp "  Pressione ENTER para começar (Ctrl+C para cancelar)..."

prompt()      { read -rp "  ${CYAN}$1${NC} [$2]: " _v; echo "${_v:-$2}"; }
prompt_pass() { read -rsp "  ${CYAN}$1${NC}: " _v; echo ""; echo "$_v"; }
prompt_req()  { local v=""; while [[ -z "$v" ]]; do read -rp "  ${CYAN}$1${NC}: " v; [[ -z "$v" ]] && echo -e "  ${RED}Campo obrigatório.${NC}"; done; echo "$v"; }

echo ""; banner_section "SERVIDOR CS2"
SERVER_NAME=$(prompt    "Nome do servidor"           "CS2 Skin Test Server")
DEFAULT_MAP=$(prompt    "Mapa padrão"                "de_dust2")
MAX_PLAYERS=$(prompt    "Max jogadores"              "16")
RCON_PASSWORD=$(prompt_req "Senha RCON")

echo ""; banner_section "STEAM"
echo -e "  ${MUTED}GSLT:    steamcommunity.com/dev/managegameservers${NC}"
echo -e "  ${MUTED}API Key: steamcommunity.com/dev/apikey${NC}\n"
GSLT_TOKEN=$(prompt_req    "GSLT Token")
STEAM_API_KEY=$(prompt_req "Steam API Key")

echo ""; banner_section "SITE DE SKINS"
AUTO_IP=$(curl -s --max-time 5 https://api.ipify.org 2>/dev/null || echo "")
SITE_URL=$(prompt "IP ou domínio" "${AUTO_IP:-SEU_IP}")
[[ "$SITE_URL" != http* ]] && SITE_URL="http://$SITE_URL"

echo ""; banner_section "BANCO DE DADOS (gerado automaticamente)"
MYSQL_ROOT_PASS=$(generate_secret 24)
MYSQL_USER_PASS=$(generate_secret 20)
SESSION_SECRET=$(generate_secret 40)
MYSQL_DB="cs2skins"; MYSQL_USER="cs2user"
ok "Senhas do banco geradas automaticamente"

echo ""; banner_section "RESUMO"
echo -e "\n  Servidor: ${BOLD}$SERVER_NAME${NC} | Mapa: $DEFAULT_MAP | Players: $MAX_PLAYERS"
echo -e "  Steam GSLT: ${MUTED}${GSLT_TOKEN:0:12}...${NC}"
echo -e "  Site: ${CYAN}$SITE_URL${NC}\n"
read -rp "  Confirmar instalação? [s/N]: " _c
[[ "${_c,,}" != "s" ]] && echo "Abortado." && exit 0

export SERVER_NAME DEFAULT_MAP MAX_PLAYERS RCON_PASSWORD
export GSLT_TOKEN STEAM_API_KEY SITE_URL
export MYSQL_ROOT_PASS MYSQL_USER_PASS SESSION_SECRET
export MYSQL_DB MYSQL_USER
export CS2_DIR="$HOME/cs2-server" REPO_DIR

cat > "$REPO_DIR/.env.generated" << EOF
# Gerado em $(date) — NÃO comite no git
SERVER_NAME="$SERVER_NAME"
DEFAULT_MAP="$DEFAULT_MAP"
MAX_PLAYERS="$MAX_PLAYERS"
RCON_PASSWORD="$RCON_PASSWORD"
GSLT_TOKEN="$GSLT_TOKEN"
STEAM_API_KEY="$STEAM_API_KEY"
APP_URL="$SITE_URL"
MYSQL_ROOT_PASSWORD="$MYSQL_ROOT_PASS"
MYSQL_USER="$MYSQL_USER"
MYSQL_PASSWORD="$MYSQL_USER_PASS"
MYSQL_DATABASE="$MYSQL_DB"
SESSION_SECRET="$SESSION_SECRET"
EOF
chmod 600 "$REPO_DIR/.env.generated"

run_phase() { echo ""; banner_section "FASE $1 — $2"; bash "$REPO_DIR/scripts/$3"; }

run_phase  1 "Dependências do sistema"          "01_prepare.sh"
run_phase  2 "SteamCMD"                         "02_steamcmd.sh"
run_phase  3 "CS2 Dedicated Server (~30 GB)"    "03_cs2_server.sh"
run_phase  4 "Metamod:Source"                   "04_metamod.sh"
run_phase  5 "CounterStrikeSharp"               "05_csharp.sh"
run_phase  6 "Plugins (WeaponPaints + mods)"    "06_plugins.sh"
run_phase  7 "Site de Skins (Docker)"           "07_webapp.sh"
run_phase  8 "Configs do servidor"              "08_server_cfg.sh"
run_phase  9 "Scripts de controle"              "09_service.sh"
run_phase 10 "Firewall"                         "10_firewall.sh"

PUBLIC_IP=$(curl -s --max-time 5 https://api.ipify.org 2>/dev/null || echo "SEU_IP")
echo -e "\n${GREEN}${BOLD}"
echo "  ╔══════════════════════════════════════════════════════════╗"
echo "  ║          ✔  INSTALAÇÃO CONCLUÍDA COM SUCESSO            ║"
echo "  ╚══════════════════════════════════════════════════════════╝"
echo -e "${NC}"
echo -e "  ${BOLD}Servidor CS2:${NC}   connect ${CYAN}$PUBLIC_IP:27015${NC}"
echo -e "  ${BOLD}Site de Skins:${NC}  ${CYAN}$SITE_URL${NC}"
echo ""
echo -e "  ${BOLD}Controle:${NC}  ~/cs2-server/start.sh | stop.sh | update.sh"
echo -e "  ${BOLD}Console:${NC}   screen -r cs2server"
echo ""
echo -e "  ${YELLOW}⚠ Abra as portas no Oracle Cloud (VCN → Security Lists):${NC}"
echo -e "  ${YELLOW}  TCP/UDP 27015, UDP 27020, TCP 80${NC}"
echo ""
echo -e "  ${MUTED}Configurações salvas: $REPO_DIR/.env.generated${NC}"
