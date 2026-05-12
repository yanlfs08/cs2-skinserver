#!/usr/bin/env bash
source "$(dirname "$0")/colors.sh"
info "Atualizando pacotes..."
sudo apt-get update -qq
info "Instalando dependências..."
sudo apt-get install -y -qq curl wget tar unzip git jq lib32gcc-s1 lib32stdc++6 \
  ca-certificates software-properties-common screen ufw iptables-persistent \
  docker.io docker-compose-plugin 2>/dev/null
sudo usermod -aG docker "$USER" 2>/dev/null || true
ok "Dependências instaladas. Docker adicionado ao grupo do usuário."
