#!/bin/bash
set -e
umask 077

echo "======================================================"
echo "    Iniciando Instalacao da Central AeroGuard        "
echo "======================================================"

# 1. Identificar IP publico da EC2
ip_publico=$(curl -s --max-time 3 https://ifconfig.me || echo "localhost")

# 2. Atualizacao do Sistema Operacional
echo "[ 1/5 ] Atualizando pacotes do sistema..."
sudo apt update -y > /dev/null 2>&1 && sudo apt upgrade -y > /dev/null 2>&1

# 3. Instalacao do Docker e dependencias
echo "[ 2/5 ] Instalando Docker..."
sudo apt install -y docker.io curl openssl > /dev/null 2>&1
sudo systemctl start docker > /dev/null 2>&1
sudo systemctl enable docker > /dev/null 2>&1

# 4. Instalacao do Docker Compose (Material SPTech)
echo "[ 3/5 ] Baixando e instalando o Docker Compose..."
sudo curl -sL "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
sudo chmod +x /usr/local/bin/docker-compose

# 5. Baixar o docker-compose.yml atualizado do repositorio
echo "[ 4/5 ] Baixando arquivo docker-compose.yml atualizado..."
curl -fsSL "https://raw.githubusercontent.com/AeroGuard-PI/docker-compose/main/docker-compose.yml" -o docker-compose.yml

# 6. Gerar arquivo .env para o ambiente e coletores
echo "[ 5/5 ] Gerando arquivo .env da aplicacao..."
if [ ! -f .env ]; then
cat > .env << ENV
AMBIENTE_PROCESSO=producao
APP_PORT=8080
DB_HOST=aeroguard-db
DB_PORT=3306
DB_DATABASE=AeroGuard
DB_USER=aeroguard_user
DB_PASSWORD=AeroGuard@2026
COLETOR_DB_HOST=${ip_publico}
COLETOR_DB_PORT=3306
COLETOR_DB_USER=aeroguard_user
COLETOR_DB_PASSWORD=AeroGuard@2026
SLACK_BOT_TOKEN=
ENV
fi

SESSION_SECRET="$(sed -n 's/^SESSION_SECRET=//p' .env | tail -n 1)"
if [ -z "$SESSION_SECRET" ] || [ "$SESSION_SECRET" = '""' ] || [ "$SESSION_SECRET" = "''" ]; then
    SESSION_SECRET="$(openssl rand -hex 32)"
    sed -i '/^SESSION_SECRET=/d' .env
    printf '\nSESSION_SECRET=%s\n' "$SESSION_SECRET" >> .env
fi
chmod 600 .env

# 7. Subir os servicos com Docker Compose
echo "-> Subindo containers da Central..."
sudo docker-compose up -d > /dev/null 2>&1

echo "======================================================"
echo "    Instalacao Concluida com Sucesso!                 "
echo "    Acesse no seu navegador: http://${ip_publico}:8080"
echo "======================================================"
