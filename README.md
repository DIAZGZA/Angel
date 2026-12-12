<div align="center">
  <img src="angel.png" alt="Angel Add-on Logo" width="200">
  <h1>🛡 Angel Sudo Agent</h1>
  <p><b>Ejecución segura de comandos Root vía SIP con autenticación TOTP</b></p>
  
  [![Add-on](https://img.shields.io/badge/Home%20Assistant-Add--on-blue?style=for-the-badge&logo=home-assistant)](https://github.com/DIAZGZA/Angel)
  [![License](https://img.shields.io/badge/License-Open%20Source-green?style=for-the-badge)](LICENSE)
</div>

[![Abrir tu instancia de Home Assistant y mostrar el diálogo para agregar un repositorio de add-ons con una URL específica ya rellenada.](https://my.home-assistant.io/badges/supervisor_add_addon_repository.svg)](https://my.home-assistant.io/redirect/supervisor_add_addon_repository/?repository_url=https%3A%2F%2Fgithub.com%2FDIAZGZA%2FAngel)

> **Créditos y Agradecimientos:** 
> Este Add-on es una adaptación y empaquetado para Home Assistant OS del excelente trabajo original de **[@carlostkd](https://github.com/carlostkd)**. Puedes encontrar su repositorio original aquí: [https://github.com/carlostkd/Angel](https://github.com/carlostkd/Angel). ¡Gracias por sentar las bases de este proyecto!

---

**Angel** es un Add-on para Home Assistant OS (HAOS) que actúa como un servidor HTTP ligero y seguro. Permite a tu sistema Home Assistant y a tu centralita Asterisk ejecutar comandos privilegiados (como *root*) de forma remota y segura, utilizando mensajes SIP y autenticación de doble factor (TOTP).

Cada comando requiere un **PIN de 6 dígitos** generado por tu aplicación de autenticación (como Aegis, Google Authenticator o Authy) que expira cada 30 segundos, garantizando que nadie pueda reutilizar un comando interceptado.

---

[![Abrir tu instancia de Home Assistant y mostrar el diálogo para agregar un repositorio de add-ons con una URL específica ya rellenada.](https://my.home-assistant.io/badges/supervisor_add_addon_repository.svg)](https://my.home-assistant.io/redirect/supervisor_add_addon_repository/?repository_url=https%3A%2F%2Fgithub.com%2FDIAZGZA%2FAngel)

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


🔒 Modelo de Seguridad
🛡️ Solo Localhost: El agente solo acepta conexiones desde 127.0.0.1 (dentro del contenedor). No está expuesto a tu red local ni a Internet.

🔐 Autenticación TOTP: Cada comando requiere un PIN válido. Los PINs expiran cada 30 segundos.

🚫 Sin reutilización: Un PIN no puede usarse dos veces.

📝 Registro de Auditoría: Todos los comandos y resultados se registran en el log del add-on.

⚡ Hilos por trabajo: Los comandos largos no bloquean el servidor, permitiendo múltiples operaciones.


## 🚀 Instalación

Haz clic en el botón de abajo para agregar este repositorio a tu tienda de Home Assistant con un solo clic:

[![Abrir tu instancia de Home Assistant y mostrar el diálogo para agregar un repositorio de add-ons con una URL específica ya rellenada.](https://my.home-assistant.io/badges/supervisor_add_addon_repository.svg)](https://my.home-assistant.io/redirect/supervisor_add_addon_repository/?repository_url=https%3A%2F%2Fgithub.com%2FDIAZGZA%2FAngel)

### Instalación Manual
Si el botón no funciona, también puedes seguir estos pasos:

Ve a Ajustes > Complementos > Tienda de Complementos.

Haz clic en los tres puntos (arriba a la derecha) y selecciona Repositorios.

Añade la URL de este repositorio: https://github.com/DIAZGZA/Angel

Busca el Add-on llamado Angel Sudo Agent y haz clic en Instalar.

Una vez instalado, ve a la pestaña Configuración del Add-on.


⚙️ Configuración desde el Panel
Una vez instalado, ve a la pestaña Configuración del Add-on. Verás las siguientes opciones:

Opción	Descripción	Ejemplo
totp_secret	Opcional. El secreto TOTP. Déjalo vacío en el primer arranque para que el Add-on genere uno automáticamente y te lo envíe por notificación.	JBSWY3DPEHPK3PXP
ha_notify_service	Obligatorio. El nombre de tu servicio de notificación de Home Assistant.	notify.mobile_app_mi_telefono
log_level	Nivel de detalle de los logs.	info (por defecto) o debug
🪄 Configuración Automática (Recomendado)
Si dejas el campo totp_secret vacío, el Add-on detectará que es la primera vez que se ejecuta, generará un secreto nuevo y te enviará una notificación push a tu móvil con el código QR listo para escanear con tu app de autenticación. Solo tienes que configurar tu ha_notify_service y pulsar Iniciar.

🛠️ Configuración Manual (Paso a Paso)
Si prefieres generar el secreto tú mismo o el Add-on no pudo enviarte la notificación, puedes hacerlo desde la terminal de Home Assistant (usando el add-on Advanced SSH & Web Terminal):

Genera el secreto y el QR:

bash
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
Guarda el Secret que aparece en pantalla.

Escanea el código QR con tu app de autenticación (Aegis, Google Auth, etc.).

En la pestaña Configuración del Add-on, pega el secreto en totp_secret, rellena tu ha_notify_service, haz clic en Guardar y luego en Iniciar.

✅ Verificar que el Agente está Activo
Puedes probar el agente directamente desde la terminal de Home Assistant usando curl:

bash
curl -s -X POST http://127.0.0.1:9999 \
-H 'Content-Type: application/json' \
-d '{"pin": "123456", "command": "whoami"}'
Sustituye 123456 por el PIN actual de tu app. Si todo está bien, debería devolver root.

📱 Conexión con Asterisk y Linphone
El Add-on ejecuta el agente y los scripts necesarios dentro de su contenedor. Para que Asterisk pueda comunicarse con él, Asterisk debe estar configurado en el mismo host o tener acceso a la red del contenedor.

Configuración de los Scripts
Asegúrate de que Asterisk llame al script correcto cuando reciba un mensaje SIP. En tu extensions.conf, el dialplan debería verse así:

asterisk
[agent-handler]
exten => _.,1,NoOp(Mensaje recibido: ${MESSAGE(body)})
 same => n,System(/usr/bin/agent-wrapper.sh "${MESSAGE(body)}")
 same => n,Hangup()
(Nota: La ruta exacta del script dentro del contenedor es /usr/bin/agent-wrapper.sh).

Enviar Comandos desde Linphone
Una vez conectado, envía mensajes SIP a tu Asterisk con el formato: Agent: PIN comando

Ejemplos:

Agent: 123456 uptime

Agent: 123456 df -h /

Agent: 123456 nmap -sn 192.168.1.0/24

Agent: 123456 cat /var/log/syslog | tail -20

⏱️ Comportamiento de las Respuestas
Comandos rápidos (< 2 min): La respuesta se devuelve directamente en el mensaje SIP.

Comandos lentos (> 2 min): El agente envía una confirmación inmediata. Cuando el comando termina, escribe el resultado en un archivo y envía una notificación push a tu teléfono a través de Home Assistant.

Para recuperar el resultado de un comando lento, envía otro mensaje: Agent: PIN cat /tmp/agent-JOBID.txt (donde JOBID es el ID proporcionado en la notificación).

📂 Referencia de Archivos (Dentro del contenedor)
Archivo	Descripción
sudo-agent.py	Servidor HTTP principal que ejecuta los comandos.
agent-message.sh	Envía el trabajo, hace polling y notifica a HA.
agent-wrapper.sh	Separa el proceso del shell de Asterisk (evita bloqueos).
/data/agent-secret.txt	Secreto TOTP (protegido, propiedad de root).
/var/log/sudo-agent.log	Registro completo de auditoría de comandos.
/tmp/agent-JOBID.txt	Archivo de resultado para comandos largos.
🛠 Solución de Problemas
<details> <summary><b>El Add-on no arranca</b></summary> Revisa los <b>Logs</b> del Add-on en el panel de Home Assistant. Si ves un error de "secreto no encontrado", asegúrate de haber guardado el <code>totp_secret</code> en la configuración y reiniciado el Add-on. </details><details> <summary><b>PIN Inválido</b></summary> Verifica que la hora de tu teléfono esté sincronizada automáticamente. Asegúrate de que el secreto en la configuración del Add-on coincide exactamente con el que escaneaste. </details><details> <summary><b>No recibo notificaciones push</b></summary> Verifica que el servicio de notificación (<code>ha_notify_service</code>) sea correcto. Puedes probarlo desde <b>Herramientas para desarrolladores</b> > <b>Servicios</b> en Home Assistant. Asegúrate de que el Add-on tiene acceso a la API de Home Assistant (esto se configura automáticamente en el <code>config.yaml</code>). </details><details> <summary><b>Comandos que se quedan colgados</b></summary> Los comandos que se ejecutan para siempre (como un <code>apt update</code> sin fin) pueden bloquear el hilo. El agente está diseñado para manejarlos, pero ten cuidado. </details><details> <summary><b>Limpieza de archivos temporales</b></summary> Los archivos de resultados en <code>/tmp</code> no se borran solos. Puedes añadir una tarea programada en HA (o un cronjob dentro del contenedor) para borrarlos: <br><br> <code>find /tmp -name 'agent-*.txt' -mtime +1 -delete</code> </details>
⚠️ Limitaciones Conocidas
No uses comillas dobles " en los comandos de Agent, usa comillas simples '.

Los comandos se ejecutan sin timeout. Ten cuidado con comandos que podrían ejecutarse indefinidamente.

El historial de trabajos se almacena en memoria. Reiniciar el agente borra el historial.

📜 Licencia
Este proyecto es de código abierto y está disponible para que lo uses, modifiques y distribuyas libremente.

Sin publicidad, sin nubes, totalmente local. 🌐

text

### 💡 ¿Qué ha cambiado para que se vea mejor?
1.  **Encabezado Visual:** He añadido un contenedor `div align="center"` con tu imagen y unas insignias (badges) de colores que imitan a las de los repositorios profesionales.
2.  **Créditos Destacados:** Los he puesto justo debajo del encabezado en un bloque de cita (`>`) para que `@carlostkd` reciba su reconocimiento de inmediato.
3.  **Tablas y Emojis:** El uso de emojis (🛡️, 🚀, ⚙️) y tablas hace que los ojos descansen y encuentren la información rápidamente.
4.  **Sección de Problemas Desplegable:** He usado las etiquetas `<details>` y `<summary>` de HTML. Ahora, la sección de "Solución de Problemas" no ocupa toda la pantalla; el usuario puede hacer clic en el problema que tenga para ver la solución. Esto da un aspecto muy limpio.
5.  **Corrección de bloques:** He cerrado todos los bloques de código correctamente y arreglado el texto suelto.
