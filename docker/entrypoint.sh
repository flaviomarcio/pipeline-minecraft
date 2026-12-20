#!/usr/bin/env bash
set -euo pipefail

if [ "${EULA:-}" != "TRUE" ]; then
  echo "ERRO: aceite a EULA da Mojang (https://aka.ms/MinecraftEULA) com EULA=TRUE"
  exit 1
fi
echo "eula=true" > /data/eula.txt

# server.properties e whitelist vem dos configs do Swarm (sobrescritos a cada start)
# Configs do Swarm sao montados com modo 0444: cp preservaria o modo e o arquivo
# ficaria somente leitura (falha no append da senha RCON e na gravacao do Paper)
chmod 644 /data/server.properties /data/whitelist.json 2>/dev/null || true
cp --no-preserve=mode /config/server.properties /data/server.properties
cp --no-preserve=mode /config/whitelist.json /data/whitelist.json

# Senha RCON vem do environment do container (porta 25575 nao publicada)
if [ -z "${RCON_PASSWORD:-}" ]; then
  echo "ERRO: variavel RCON_PASSWORD ausente"
  exit 1
fi
echo "rcon.password=${RCON_PASSWORD}" >> /data/server.properties

# Plugins da imagem (remove versoes antigas do AuthMe)
mkdir -p /data/plugins
rm -f /data/plugins/AuthMe-*.jar
cp /opt/minecraft/plugins/*.jar /data/plugins/

# exec: java recebe o SIGTERM do Swarm e salva o mundo antes de parar
exec java \
  -Xms"${MEMORY:-4G}" -Xmx"${MEMORY:-4G}" \
  -XX:+UseG1GC -XX:+ParallelRefProcEnabled -XX:MaxGCPauseMillis=200 \
  -XX:+UnlockExperimentalVMOptions -XX:+DisableExplicitGC -XX:+AlwaysPreTouch \
  -Duser.timezone=America/Sao_Paulo \
  -jar /opt/minecraft/paper.jar --nogui
