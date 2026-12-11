#!/usr/bin/with-contenv bashio

SECRET=$(bashio::config 'totp_secret')

if [ -z "$SECRET" ]; then
    bashio::log.warning "Falta configurar 'totp_secret' en la pestaña de configuración del Add-on."
fi

echo "$SECRET" > /app/agent-secret.txt
chmod 600 /app/agent-secret.txt

bashio::log.info "Iniciando Angel Sudo Agent en 127.0.0.1:9999..."
exec python3 /app/sudo-agent.py
