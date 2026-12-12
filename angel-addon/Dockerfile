ARG BUILD_FROM=ghcr.io/home-assistant/base:latest
FROM $BUILD_FROM

# Instalar dependencias
RUN apk add --no-cache python3 py3-pip bash curl

# AÑADIR EL FLAG --break-system-packages
RUN pip3 install --no-cache-dir --break-system-packages pyotp qrcode Pillow

# Copiar la carpeta rootfs (esto meterá los scripts automáticamente en /usr/bin/)
COPY rootfs /

# Copiar el script de inicio
COPY run.sh /run.sh
RUN chmod a+x /run.sh /usr/bin/agent-message.sh /usr/bin/agent-wrapper.sh /usr/bin/sudo-agent.py

CMD [ "/run.sh" ]
