#!/usr/bin/env bashio
set -e

# Leer configuración
TOTP_SECRET=$(bashio::config 'totp_secret')
HA_NOTIFY_SERVICE=$(bashio::config 'ha_notify_service')
LOG_LEVEL=$(bashio::config 'log_level')

# --- LÓGICA DE PRIMER ARRANQUE (Generación automática de TOTP) ---
if [ -z "$TOTP_SECRET" ]; then
    bashio::log.warning "No se ha configurado un secreto TOTP. Generando uno nuevo automáticamente..."
    
    # Usar Python para generar el secreto y la URI del QR
    TOTP_INFO=$(python3 -c "
import pyotp
secret = pyotp.random_base32()
totp = pyotp.TOTP(secret)
uri = totp.provisioning_uri(name='Angel Addon', issuer_name='HomeAssistant')
print(f'{secret}|{uri}')
")
    
    # Separar el secreto y la URI
    TOTP_SECRET=$(echo "$TOTP_INFO" | cut -d'|' -f1)
    TOTP_URI=$(echo "$TOTP_INFO" | cut -d'|' -f2)
    
    # Guardar el secreto generado en el archivo de opciones de HA (opcional, pero útil)
    # Nota: Modificar las opciones directamente puede ser complicado, 
    # así que lo guardamos en /data para que el agente lo lea de ahí.
    echo "$TOTP_SECRET" > /data/agent-secret.txt
    chmod 600 /data/agent-secret.txt
    
    bashio::log.info "Nuevo secreto TOTP generado y guardado en /data/agent-secret.txt"
    
    # Enviar notificación a Home Assistant con el QR y el secreto
    if [ -n "$HA_NOTIFY_SERVICE" ]; then
        # Usamos la API de supervisor para llamar al servicio de notificación
        # Enviamos la imagen del QR usando un servicio de generación de QR externo o local
        # Para simplificar y asegurar que funcione sin dependencias externas, enviaremos el texto y un enlace a un generador de QR.
        
        # Codificar la URI para que sea segura en la URL
        ENCODED_URI=$(python3 -c "import urllib.parse; print(urllib.parse.quote('$TOTP_URI'))")
        
        # URL de la API de Google Charts para generar el QR (Alternativa: quickchart.io)
        QR_IMAGE_URL="https://quickchart.io/qr?text=${ENCODED_URI}&size=400"
        
        curl -s -X POST \
            -H "Authorization: Bearer $SUPERVISOR_TOKEN" \
            -H "Content-Type: application/json" \
            -d "{
                \"title\": \"🛡️ Angel Addon - Configuración Inicial\",
                \"message\": \"El add-on se ha iniciado por primera vez. Escanea el código QR adjunto o introduce este secreto manualmente en tu app de autenticación: $TOTP_SECRET\",
                \"data\": {
                    \"image\": \"$QR_IMAGE_URL\"
                }
            }" \
            "http://supervisor/core/api/services/${HA_NOTIFY_SERVICE}/notify"
    else
        bashio::log.warning "No se ha configurado 'ha_notify_service'. No se pudo enviar la notificación con el QR."
    fi
else
    # Si el usuario ya lo configuró desde el panel, lo guardamos en /data
    echo "$TOTP_SECRET" > /data/agent-secret.txt
    chmod 600 /data/agent-secret.txt
    bashio::log.info "Usando el secreto TOTP configurado desde el panel."
fi

# Exportar variables de entorno para tus scripts
export TOTP_SECRET_FILE="/data/agent-secret.txt"
export HA_NOTIFY_SERVICE
export LOG_LEVEL

bashio::log.info "Iniciando Angel Sudo Agent..."
exec python3 /usr/bin/sudo-agent.py
