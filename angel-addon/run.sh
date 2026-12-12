#!/usr/bin/with-contenv bashio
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
    
    # Guardar el secreto generado
    echo "$TOTP_SECRET" > /data/agent-secret.txt
    chmod 600 /data/agent-secret.txt
    
    bashio::log.info "Nuevo secreto TOTP generado y guardado en /data/agent-secret.txt"

    # --- NUEVO: Generar imagen QR localmente y guardarla en /config/www ---
    # Asegurarse de que el directorio existe (por si acaso)
    mkdir -p /config/www
    python3 -c "
import qrcode
uri = '$TOTP_URI'
img = qrcode.make(uri)
img.save('/config/www/totp_qr.png')
"
    bashio::log.info "Imagen QR guardada en /config/www/totp_qr.png"

    # --- NUEVO: Crear notificación persistente en el panel lateral de HA ---
    # Usamos la API de Home Assistant Core para persistent_notification
    curl -s -X POST \
        -H "Authorization: Bearer $SUPERVISOR_TOKEN" \
        -H "Content-Type: application/json" \
        -d "{
            \"title\": \"🛡️ Angel Addon - Secreto TOTP Generado\",
            \"message\": \"Se ha generado un nuevo secreto TOTP. Escanea este código QR con tu app de autenticación.\\n\\n![QR](/local/totp_qr.png)\\n\\n**Secreto manual (si el QR falla):** $TOTP_SECRET\"
        }" \
        "http://supervisor/core/api/services/persistent_notification/create"

    # --- Mantener la notificación push al móvil (opcional) ---
    if [ -n "$HA_NOTIFY_SERVICE" ] && [ "$HA_NOTIFY_SERVICE" != "notify.mobile_app_tu_telefono" ]; then
        bashio::log.info "Enviando notificación push al móvil..."
        ENCODED_URI=$(python3 -c "import urllib.parse; print(urllib.parse.quote('$TOTP_URI'))")
        QR_IMAGE_URL="https://quickchart.io/qr?text=${ENCODED_URI}&size=400"
        
        curl -s -X POST \
            -H "Authorization: Bearer $SUPERVISOR_TOKEN" \
            -H "Content-Type: application/json" \
            -d "{
                \"title\": \"🛡️ Angel Addon - Configuración Inicial\",
                \"message\": \"El add-on se ha iniciado por primera vez. Escanea el código QR adjunto o introduce este secreto manualmente: $TOTP_SECRET\",
                \"data\": {
                    \"image\": \"$QR_IMAGE_URL\"
                }
            }" \
            "http://supervisor/core/api/services/${HA_NOTIFY_SERVICE}/notify"
    else
        bashio::log.info "No se ha configurado 'ha_notify_service' válido. Omitiendo notificación push al móvil."
    fi

else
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
