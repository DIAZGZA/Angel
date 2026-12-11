ARG BUILD_FROM
FROM $BUILD_FROM

# Instalar Python, pip, bash y curl
RUN apk add --no-cache python3 py3-pip bash curl
RUN pip3 install pyotp qrcode --break-system-packages

# Copiar los scripts al contenedor
WORKDIR /app
COPY sudo-agent.py agent-message.sh agent-wrapper.sh run.sh /app/

RUN chmod a+x /app/run.sh /app/agent-message.sh /app/agent-wrapper.sh

CMD [ "/app/run.sh" ]
