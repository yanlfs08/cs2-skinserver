#!/usr/bin/env bash
source "$(dirname "$0")/colors.sh"
sudo ufw allow ssh >/dev/null; sudo ufw allow 80/tcp >/dev/null
sudo ufw allow 27015/tcp >/dev/null; sudo ufw allow 27015/udp >/dev/null
sudo ufw allow 27020/udp >/dev/null; sudo ufw --force enable >/dev/null
sudo iptables -I INPUT -p tcp --dport 80    -j ACCEPT 2>/dev/null || true
sudo iptables -I INPUT -p tcp --dport 27015 -j ACCEPT 2>/dev/null || true
sudo iptables -I INPUT -p udp --dport 27015 -j ACCEPT 2>/dev/null || true
sudo iptables -I INPUT -p udp --dport 27020 -j ACCEPT 2>/dev/null || true
sudo netfilter-persistent save >/dev/null 2>&1 || true
ok "Firewall: portas 80, 27015 (TCP/UDP), 27020 (UDP) abertas"
echo ""
echo -e "  \033[1;33m⚠ AÇÃO MANUAL NO ORACLE CLOUD:\033[0m"
echo -e "  Networking → VCN → Security Lists → Ingress Rules"
echo -e "  Adicione: TCP 80, TCP/UDP 27015, UDP 27020"
