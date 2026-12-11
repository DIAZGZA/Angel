ARG BUILD_FROM=ghcr.io/home-assistant/base:latest
FROM $BUILD_FROM

# Instalar Python y dependencias del sistema
RUN apk add --no-cache python3 py3-pip bash curl

# Instalar librerías de Python necesarias
RUN pip3 install --no-cache-dir pyotp qrcode

# Copiar los scripts al contenedor
# Asumimos que tus scripts están en la misma carpeta que este Dockerfile
COPY sudo-agent.py /usr/bin/sudo-agent.py
COPY agent-message.sh /usr/bin/agent-message.sh
COPY agent-wrapper.sh /usr/bin/agent-wrapper.sh
COPY run.sh /run.sh

# Dar permisos de ejecución
RUN chmod a+x /run.sh /usr/bin/agent-message.sh /usr/bin/agent-wrapper.sh

# El comando de inicio
CMD [ "/run.sh" ]
