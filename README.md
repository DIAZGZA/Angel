# 🛡 Angel Sudo Agent (Home Assistant Add-on)

## Ejecución segura de comandos Root vía SIP con autenticación TOTP

**Angel** es un Add-on para Home Assistant OS (HAOS) que actúa como un servidor HTTP ligero y seguro. Permite a tu sistema Home Assistant y a tu centralita Asterisk ejecutar comandos privilegiados (como root) de forma remota y segura, utilizando mensajes SIP y autenticación de doble factor (TOTP).

Cada comando requiere un PIN de 6 dígitos generado por tu aplicación de autenticación (como Aegis, Google Authenticator o Authy) que expira cada 30 segundos, garantizando que nadie pueda reutilizar un comando interceptado.

---

## 🏗 Arquitectura

El flujo de comunicación es el siguiente:

```text
Teléfono (Linphone) 
       ↓ (Mensaje SIP)
Asterisk Dialplan 
       ↓ (Ejecuta script)
agent-wrapper.sh → agent-message.sh
       ↓ (POST HTTP local)
Sudo Agent (Puerto 9999 en localhost)
       ↓ (Verifica PIN TOTP)
Ejecuta comando como ROOT
       ↓
Notificación Push a tu HA ← Escribe resultado en archivo

---
🔒 Modelo de Seguridad
Solo Localhost: El agente solo acepta conexiones desde 127.0.0.1 (dentro del contenedor). No está expuesto a tu red local ni a Internet.

Autenticación TOTP: Cada comando requiere un PIN válido. Los PINs expiran cada 30 segundos.

Sin reutilización: Un PIN no puede usarse dos veces.

Registro de Auditoría: Todos los comandos y resultados se registran en el log del add-on.

Hilos por trabajo: Los comandos largos no bloquean el servidor, permitiendo múltiples operaciones.



🚀 Instalación
Al ser un Add-on, la instalación se realiza directamente desde Home Assistant.

En Home Assistant, ve a Ajustes > Complementos > Tienda de Complementos.

Haz clic en los tres puntos (arriba a la derecha) y selecciona Repositorios.

Añade la URL de este repositorio:
https://github.com/DIAZGZA/Angel

Busca el Add-on llamado Angel Sudo Agent y haz clic en Instalar.

Una vez instalado, ve a la pestaña Configuración del Add-on (aquí es donde se configura todo).

⚙️ Configuración desde el Panel
Una vez instalado, ve a la pestaña Configuración del Add-on. Verás las siguientes opciones:

Opción	Descripción	Ejemplo
totp_secret	Obligatorio. El secreto TOTP que generarás en el paso siguiente.	JBSWY3DPEHPK3PXP
ha_notify_service	Obligatorio. El nombre de tu servicio de notificación de Home Assistant.	notify.mobile_app_mi_telefono
log_level	Nivel de detalle de los logs.	info (por defecto) o debug
Paso 1: Generar tu Secreto TOTP
Para que el Add-on funcione, necesitas generar un secreto y escanearlo con tu teléfono. Puedes hacerlo desde la terminal de Home Assistant o desde cualquier ordenador con Python.

Ejecuta este comando en tu terminal (puedes usar el add-on Advanced SSH & Web Terminal):



python3 -c "
import pyotp
import qrcode
secret = pyotp.random_base32()
print(f'Secret: {secret}')
totp = pyotp.TOTP(secret)
uri = totp.provisioning_uri(name='HomeAssistant Agent', issuer_name='Angel Addon')
qr = qrcode.QRCode()
qr.add_data(uri)
qr.make()
qr.print_ascii()
"



Guarda el Secret que aparece en pantalla (lo necesitarás en la configuración del Add-on).

Escanea el código QR con tu app de autenticación (Aegis, Google Auth, etc.).

Paso 2: Configurar las Opciones del Add-on
En la pestaña Configuración del Add-on, pega el secreto generado en el campo totp_secret.

Escribe el nombre de tu servicio de notificación en ha_notify_service. Por ejemplo, si tu teléfono se llama "Mi Telefono", el servicio suele ser notify.mobile_app_mi_telefono.

Haz clic en Guardar.

Ve a la pestaña Info y pulsa Iniciar (o Reiniciar) el Add-on.

Paso 3: Verificar que el Agente está Activo
Puedes probar el agente directamente desde la terminal de Home Assistant usando curl:


curl -s -X POST http://127.0.0.1:9999 \
-H 'Content-Type: application/json' \
-d '{"pin": "123456", "command": "whoami"}'



Sustituye 123456 por el PIN actual que muestra tu aplicación de autenticación. Si todo está bien, debería devolver root.

📱 Conexión con Asterisk y Linphone
El Add-on ejecuta el agente y los scripts necesarios dentro de su contenedor. Para que Asterisk pueda comunicarse con él, Asterisk debe estar configurado en el mismo host o tener acceso a la red del contenedor.

Configuración de los Scripts
Los archivos agent-wrapper.sh y agent-message.sh vienen incluidos en la imagen del Add-on. Sin embargo, debes asegurarte de que Asterisk llame al script correcto cuando reciba un mensaje SIP.

En tu extensions.conf de Asterisk, el dialplan debería verse así:


[agent-handler]
exten => _.,1,NoOp(Mensaje recibido: ${MESSAGE(body)})
 same => n,System(/usr/bin/agent-wrapper.sh "${MESSAGE(body)}")
 same => n,Hangup()

(Nota: La ruta exacta del script dentro del contenedor es /usr/bin/agent-wrapper.sh).

Enviar Comandos desde Linphone
Una vez conectado, puedes enviar mensajes SIP a tu Asterisk con el siguiente formato:



Agent: PIN comando

Ejemplos:

Agent: 123456 uptime

Agent: 123456 df -h /

Agent: 123456 nmap -sn 192.168.1.0/24

Agent: 123456 cat /var/log/syslog | tail -20

Comportamiento de las Respuestas
Comandos rápidos (menos de 2 minutos): La respuesta se devuelve directamente en el mensaje SIP.

Comandos lentos (más de 2 minutos): El agente envía una confirmación inmediata. Cuando el comando termina, escribe el resultado en un archivo y envía una notificación push a tu teléfono a través de Home Assistant.

Para recuperar el resultado de un comando lento, envía otro mensaje:
Agent: PIN cat /tmp/agent-JOBID.txt (donde JOBID es el ID que te habrá proporcionado la notificación).

📂 Referencia de Archivos (Dentro del contenedor)
Archivo	Descripción
sudo-agent.py	Servidor HTTP principal que ejecuta los comandos.
agent-message.sh	Envía el trabajo, hace polling y notifica a HA.
agent-wrapper.sh	Separa el proceso del shell de Asterisk (para evitar bloqueos).
/data/agent-secret.txt	Secreto TOTP (protegido, propiedad de root).
/var/log/sudo-agent.log	Registro completo de auditoría de comandos.
/tmp/agent-JOBID.txt	Archivo de resultado para comandos largos.
🛠 Solución de Problemas
El Add-on no arranca
Revisa los Logs del Add-on en el panel de Home Assistant. Si ves un error de "secreto no encontrado", asegúrate de haber guardado el totp_secret en la configuración y reiniciado el Add-on.

PIN Inválido
Verifica que la hora de tu teléfono esté sincronizada automáticamente.

Asegúrate de que el secreto en la configuración del Add-on coincide exactamente con el que escaneaste.

No recibo notificaciones push
Verifica que el servicio de notificación (ha_notify_service) sea correcto. Puedes probarlo desde Herramientas para desarrolladores > Servicios en Home Assistant.

Asegúrate de que el Add-on tiene acceso a la API de Home Assistant (esto se configura automáticamente en el config.yaml).

Comandos que se quedan colgados
Los comandos que se ejecutan para siempre (como un apt update sin fin) pueden bloquear el hilo. El agente está diseñado para manejarlos, pero ten cuidado.

Limpieza de archivos temporales
Los archivos de resultados en /tmp no se borran solos. Puedes añadir una tarea programada en HA (o un cronjob dentro del contenedor) para borrarlos:



find /tmp -name 'agent-*.txt' -mtime +1 -delete


⚠️ Limitaciones Conocidas
No uses comillas dobles " en los comandos de Agent, usa comillas simples '.

Los comandos se ejecutan sin timeout. Ten cuidado con comandos que podrían ejecutarse indefinidamente.

El historial de trabajos se almacena en memoria. Reiniciar el agente borra el historial.



# 🛡 Angel Sudo Agent (Home Assistant Add-on)

> **Créditos y Agradecimientos:** 
> Este Add-on es una adaptación y empaquetado para Home Assistant OS del excelente trabajo original de **[@carlostkd](https://github.com/carlostkd)**. Puedes encontrar su repositorio original aquí: [https://github.com/carlostkd/Angel](https://github.com/carlostkd/Angel). ¡Gracias por sentar las bases de este proyecto!

## Ejecución segura de comandos Root vía SIP con autenticación TOTP
...
📜 Licencia
Este proyecto es de código abierto y está disponible para que lo uses, modifiques y distribuyas libremente.

Sin publicidad, sin nubes, totalmente local.

