# Usa una imagen base oficial de Home Assistant
ARG BUILD_FROM
FROM $BUILD_FROM

# Instala las dependencias necesarias (Python, pip, etc.)
RUN apk add --no-cache python3 py3-pip
RUN pip3 install --no-cache-dir pyotp qrcode

# Copia los scripts de tu agente al contenedor
COPY rootfs /
# Asegúrate de que el script de inicio sea ejecutable
RUN chmod a+x /run.sh

# El comando que se ejecutará al iniciar el contenedor
CMD [ "/run.sh" ]