#!/usr/bin/env bashio
# 'bashio' es una librería de HA que facilita la lectura de opciones.

set -e

# Lee las opciones de configuración introducidas por el usuario en el panel.
TOTP_SECRET=$(bashio::config 'totp_secret')
HA_NOTIFY_SERVICE=$(bashio::config 'ha_notify_service')
LOG_LEVEL=$(bashio::config 'log_level')

# Guarda el secreto TOTP en un archivo para que tu script de Python lo lea.
# Es importante proteger este archivo dentro del contenedor.
echo "$TOTP_SECRET" > /data/agent-secret.txt
chmod 600 /data/agent-secret.txt

# Exporta las variables para que estén disponibles para el script de Python y otros scripts.
export TOTP_SECRET_FILE="/data/agent-secret.txt"
export HA_NOTIFY_SERVICE
export LOG_LEVEL

bashio::log.info "Iniciando Angel Sudo Agent..."
# Inicia tu servidor Python en primer plano.
# Es crucial que el proceso no se daemonice para que el contenedor siga vivo.
exec python3 /usr/bin/sudo-agent.py