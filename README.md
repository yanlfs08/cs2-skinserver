# CS2 Skin Server

Setup automatizado de servidor **Counter-Strike 2** com sistema de configuração de skins via web.

## O que é instalado

| Componente | Descrição |
|---|---|
| CS2 Dedicated Server | Servidor de jogo via SteamCMD |
| Metamod:Source | Loader de plugins |
| CounterStrikeSharp | Framework de plugins em C# |
| WeaponPaints | Sistema de skins (armas, facas, luvas, agentes) |
| K4-SimpleRank | Sistema de ranking de jogadores |
| CS2 Menu Manager | Menus customizados no jogo |
| Fake RCON | RCON seguro via plugin |
| Site de Skins | App web com login Steam para configurar skins |
| MySQL | Banco de dados (Docker) |
| Nginx | Proxy reverso (Docker) |

## Requisitos

- Ubuntu 22.04 LTS (recomendado)
- ~35 GB de espaço livre (CS2 server ~30 GB)
- RAM: mínimo 8 GB (recomendado 16+ GB para servidor + site)
- Usuário com `sudo` configurado (não rodar como root)
- Conta Steam com Prime (para GSLT)

## Instalação

```bash
# Clone o repositório
git clone https://github.com/SEU_USUARIO/cs2-skin-server.git
cd cs2-skin-server

# Torne o script executável e rode
chmod +x install.sh
./install.sh
```

O script vai perguntar interativamente:

| Campo | Onde obter |
|---|---|
| Nome do servidor | Qualquer nome |
| Senha RCON | Invente uma senha forte |
| Mapa padrão | Ex: `de_dust2`, `de_mirage` |
| GSLT Token | [steamcommunity.com/dev/managegameservers](https://steamcommunity.com/dev/managegameservers) |
| Steam API Key | [steamcommunity.com/dev/apikey](https://steamcommunity.com/dev/apikey) |
| URL do site | IP ou domínio da VPS |

Ao final (~30-40 min dependendo da conexão), o servidor CS2 estará rodando e o site acessível.

## Após a instalação

### Abrir portas no Oracle Cloud

No painel [console.oracle.com](https://console.oracle.com):
> Networking → Virtual Cloud Networks → Sua VCN → Security Lists → Default → Ingress Rules

Adicione:
| Protocolo | Porta | Uso |
|---|---|---|
| TCP | 80 | Site de skins |
| TCP | 27015 | CS2 Server |
| UDP | 27015 | CS2 Server |
| UDP | 27020 | SourceTV |

### Comandos úteis

```bash
# CS2 Server
~/cs2-server/start.sh      # iniciar
~/cs2-server/stop.sh       # parar
~/cs2-server/update.sh     # atualizar
screen -r cs2server        # ver console

# Site + banco de dados
cd ~/cs2-web
docker compose logs -f     # ver logs
docker compose restart     # reiniciar
```

## Como funciona o sistema de skins

```
Jogador entra no servidor
│
├── Sem cadastro
│   └── !ws → "Cadastre-se em http://seusite"
│       Skins padrão aplicadas
│
└── Com cadastro (login Steam no site)
    ├── Skins aplicadas automaticamente ao conectar
    ├── !wp → sincroniza skins do banco
    └── !ws → link do site para reconfigurar
```

1. Jogador acessa o site e faz login com Steam
2. Configura skins para cada arma (rifles, pistolas, facas, luvas...)
3. Conecta ao servidor CS2
4. As skins são carregadas automaticamente

## Estrutura do repositório

```
cs2-skin-server/
├── install.sh          ← Script principal (rode este)
├── scripts/
│   ├── colors.sh       ← Helpers e utilitários
│   ├── 01_prepare.sh   ← Dependências do sistema
│   ├── 02_steamcmd.sh  ← SteamCMD
│   ├── 03_cs2_server.sh← CS2 Dedicated Server
│   ├── 04_metamod.sh   ← Metamod:Source
│   ├── 05_csharp.sh    ← CounterStrikeSharp
│   ├── 06_plugins.sh   ← Todos os plugins CS2
│   ├── 07_webapp.sh    ← Docker (site + MySQL + Nginx)
│   ├── 08_server_cfg.sh← Configs do servidor
│   ├── 09_service.sh   ← systemd + scripts de controle
│   └── 10_firewall.sh  ← UFW + iptables
├── webapp/             ← Aplicação web Node.js/Express
│   ├── server.js       ← Backend + API REST
│   ├── public/
│   │   └── index.html  ← Frontend SPA
│   ├── db/
│   │   └── init.sql    ← Schema do banco
│   ├── Dockerfile
│   └── package.json
└── nginx/
    └── nginx.conf      ← Proxy reverso
```

## Licença

MIT
