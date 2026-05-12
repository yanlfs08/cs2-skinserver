#!/usr/bin/env bash
source "$(dirname "$0")/colors.sh"
WEBAPP_DEST="$HOME/cs2-web"
CSS_CONFIGS="$CS2_DIR/game/csgo/addons/counterstrikesharp/configs"
info "Copiando arquivos do site para $WEBAPP_DEST..."
cp -r "$REPO_DIR/webapp" "$WEBAPP_DEST"
mkdir -p "$WEBAPP_DEST/nginx"
cp "$REPO_DIR/nginx/nginx.conf" "$WEBAPP_DEST/nginx/"

cat > "$WEBAPP_DEST/.env" << EOF
APP_URL=${SITE_URL}
MYSQL_ROOT_PASSWORD=${MYSQL_ROOT_PASS}
MYSQL_DATABASE=${MYSQL_DB}
MYSQL_USER=${MYSQL_USER}
MYSQL_PASSWORD=${MYSQL_USER_PASS}
STEAM_API_KEY=${STEAM_API_KEY}
SESSION_SECRET=${SESSION_SECRET}
CSS_ADMINS_PATH=/cs2-configs/admins.json
EOF

cat > "$WEBAPP_DEST/docker-compose.yml" << EOF
version: '3.8'
services:
  mysql:
    image: mysql:8.0
    container_name: cs2_mysql
    restart: unless-stopped
    environment:
      MYSQL_ROOT_PASSWORD: \${MYSQL_ROOT_PASSWORD}
      MYSQL_DATABASE: \${MYSQL_DATABASE}
      MYSQL_USER: \${MYSQL_USER}
      MYSQL_PASSWORD: \${MYSQL_PASSWORD}
    ports:
      - "3306:3306"
    volumes:
      - mysql_data:/var/lib/mysql
      - ./webapp/db/init.sql:/docker-entrypoint-initdb.d/init.sql
    networks: [cs2net]
    healthcheck:
      test: ["CMD","mysqladmin","ping","-h","localhost"]
      interval: 10s
      timeout: 5s
      retries: 5
  app:
    build: ./webapp
    container_name: cs2_web
    restart: unless-stopped
    depends_on:
      mysql:
        condition: service_healthy
    env_file: .env
    environment:
      PORT: 3000
      MYSQL_HOST: mysql
      MYSQL_PORT: 3306
    volumes:
      - ${CSS_CONFIGS}:/cs2-configs:rw
    networks: [cs2net]
  nginx:
    image: nginx:alpine
    container_name: cs2_nginx
    restart: unless-stopped
    ports: ["80:80"]
    volumes:
      - ./nginx/nginx.conf:/etc/nginx/conf.d/default.conf:ro
    depends_on: [app]
    networks: [cs2net]
networks:
  cs2net:
    driver: bridge
volumes:
  mysql_data:
EOF

info "Iniciando Docker..."
cd "$WEBAPP_DEST"
if docker ps &>/dev/null; then docker compose up -d --build
else sudo docker compose up -d --build; fi
ok "Containers iniciados. Aguardando MySQL..."
sleep 15
docker ps | grep -q cs2_mysql && ok "MySQL rodando" || warn "Verifique: docker compose logs mysql"
docker ps | grep -q cs2_web   && ok "Site rodando em $SITE_URL" || warn "Verifique: docker compose logs app"
