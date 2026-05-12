#!/usr/bin/env bash
# setup_github.sh — Cria o repositório no GitHub e faz o primeiro push
#
# Uso: ./setup_github.sh [nome-do-repo] [--public|--private]
#
# Requer: git e GitHub CLI (gh)
# Instalar gh: https://cli.github.com

set -euo pipefail

REPO_NAME="${1:-cs2-skin-server}"
VISIBILITY="${2:---public}"
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# ─── Verificar ferramentas ────────────────────────────────────────────────────
if ! command -v git &>/dev/null; then
  echo "❌ git não encontrado. Instale: sudo apt install git"
  exit 1
fi

if ! command -v gh &>/dev/null; then
  echo "GitHub CLI (gh) não encontrado. Instalando..."
  curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg \
    | sudo dd of=/usr/share/keyrings/githubcli-archive-keyring.gpg
  echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" \
    | sudo tee /etc/apt/sources.list.d/github-cli.list > /dev/null
  sudo apt update -qq && sudo apt install -y gh
fi

# ─── Autenticar no GitHub ─────────────────────────────────────────────────────
if ! gh auth status &>/dev/null; then
  echo ""
  echo "→ Faça login no GitHub:"
  gh auth login
fi

GH_USER=$(gh api user --jq '.login')
echo "✔ Logado como: $GH_USER"

# ─── Inicializar git ──────────────────────────────────────────────────────────
cd "$REPO_DIR"

if [[ ! -d ".git" ]]; then
  git init
  git branch -M main
  echo "✔ Repositório git inicializado"
fi

# Configurar git se necessário
git config user.email "$(gh api user --jq '.email // "user@example.com"')" 2>/dev/null || true
git config user.name  "$GH_USER" 2>/dev/null || true

# ─── Criar repositório no GitHub ─────────────────────────────────────────────
echo ""
echo "→ Criando repositório '$REPO_NAME' no GitHub..."

if gh repo view "$GH_USER/$REPO_NAME" &>/dev/null; then
  echo "⚠  Repositório $GH_USER/$REPO_NAME já existe. Usando existente."
else
  gh repo create "$REPO_NAME" \
    "$VISIBILITY" \
    --description "CS2 Skin Server — Setup automatizado com site de configuração de skins" \
    --source="$REPO_DIR" \
    --remote=origin \
    --push 2>/dev/null || true
fi

# ─── Commit e push ────────────────────────────────────────────────────────────
git add -A

# Ignorar .env.generated e outros segredos
git reset HEAD .env.generated 2>/dev/null || true
git reset HEAD "*.env"        2>/dev/null || true

git commit -m "🎮 CS2 Skin Server — setup inicial

- Script de instalação automatizado (install.sh)
- CS2 Dedicated Server + Metamod + CounterStrikeSharp
- Plugins: WeaponPaints, K4-SimpleRank, CS2MenuManager, FakeRCON
- Site web (Node.js/Express + Steam OpenID + MySQL)
- Docker Compose para site + banco + nginx" \
  --allow-empty 2>/dev/null || true

# Configurar remote se necessário
if ! git remote get-url origin &>/dev/null; then
  git remote add origin "https://github.com/$GH_USER/$REPO_NAME.git"
fi

git push -u origin main --force

echo ""
echo "╔══════════════════════════════════════════════════════════════╗"
echo "║            ✔  Repositório publicado no GitHub!              ║"
echo "╚══════════════════════════════════════════════════════════════╝"
echo ""
echo "  URL: https://github.com/$GH_USER/$REPO_NAME"
echo ""
echo "  Para instalar em qualquer VPS:"
echo "  git clone https://github.com/$GH_USER/$REPO_NAME.git"
echo "  cd $REPO_NAME && chmod +x install.sh && ./install.sh"
echo ""
