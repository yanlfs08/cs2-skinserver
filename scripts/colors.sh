#!/usr/bin/env bash
BOLD='\033[1m'; NC='\033[0m'
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'
BLUE='\033[0;34m'; CYAN='\033[0;36m'; MUTED='\033[0;37m'
ok()   { echo -e "  ${GREEN}✔${NC}  $1"; }
info() { echo -e "  ${CYAN}→${NC}  $1"; }
warn() { echo -e "  ${YELLOW}⚠${NC}  $1"; }
err()  { echo -e "  ${RED}✘${NC}  $1" >&2; exit 1; }
banner_section() { echo -e "\n  ${BLUE}${BOLD}▸ $1${NC}\n  ${BLUE}$(printf '─%.0s' {1..55})${NC}"; }
generate_secret() { local len="${1:-32}"; tr -dc 'a-zA-Z0-9' < /dev/urandom | head -c "$len" 2>/dev/null || openssl rand -base64 "$len" | tr -dc 'a-zA-Z0-9' | head -c "$len"; }
gh_download_plugin() {
  local REPO="$1" NAME="$2" FILTER="${3:-.zip}"
  local ADDONS_DIR="${CS2_DIR}/game/csgo/addons"
  local CSS_DIR="${ADDONS_DIR}/counterstrikesharp"
  local PLUGINS_DIR="${CSS_DIR}/plugins"
  info "Baixando $NAME..."
  local RELEASE_JSON DL_URL VERSION TMP_DIR
  RELEASE_JSON=$(curl -s "https://api.github.com/repos/${REPO}/releases/latest") || { warn "Falha API GitHub para $NAME"; return 1; }
  DL_URL=$(echo "$RELEASE_JSON" | grep -o '"browser_download_url": *"[^"]*'"$FILTER"'[^"]*"' | head -1 | cut -d'"' -f4)
  [[ -z "$DL_URL" ]] && DL_URL=$(echo "$RELEASE_JSON" | grep -o '"browser_download_url": *"[^"]*\.zip[^"]*"' | head -1 | cut -d'"' -f4)
  [[ -z "$DL_URL" ]] && { warn "Release não encontrado para $NAME"; return 1; }
  VERSION=$(echo "$RELEASE_JSON" | grep -o '"tag_name": *"[^"]*"' | cut -d'"' -f4)
  TMP_DIR=$(mktemp -d)
  wget -q "$DL_URL" -O "$TMP_DIR/plugin.zip"
  unzip -q -o "$TMP_DIR/plugin.zip" -d "$TMP_DIR/out/"
  if [[ -d "$TMP_DIR/out/addons" ]]; then cp -r "$TMP_DIR/out/addons/." "$ADDONS_DIR/";
  elif [[ -d "$TMP_DIR/out/counterstrikesharp" ]]; then cp -r "$TMP_DIR/out/counterstrikesharp/." "$CSS_DIR/";
  elif find "$TMP_DIR/out" -name "*.dll" -maxdepth 3 | grep -q .; then
    mkdir -p "$PLUGINS_DIR/$NAME"
    find "$TMP_DIR/out" -name "*.dll" -exec cp {} "$PLUGINS_DIR/$NAME/" \;
    find "$TMP_DIR/out" -name "*.json" -exec cp {} "$PLUGINS_DIR/$NAME/" \; 2>/dev/null || true
  else cp -r "$TMP_DIR/out/." "$PLUGINS_DIR/$NAME/" 2>/dev/null || true; fi
  rm -rf "$TMP_DIR"
  ok "$NAME $VERSION instalado"
}
