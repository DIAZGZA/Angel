# 🛡 Angel Sudo Agent - Documentación

Bienvenido a la documentación oficial del add-on **Angel Sudo Agent**. Este add-on te permite ejecutar comandos privilegiados (root) de forma segura desde tu centralita Asterisk o desde Home Assistant, utilizando autenticación de doble factor (TOTP).

---

## ⚙️ Configuración desde el Panel

Una vez instalado el add-on, ve a la pestaña **Configuración**. Verás las siguientes opciones:

| Opción | Descripción | Ejemplo |
| :--- | :--- | :--- |
| `totp_secret` | **Opcional.** Déjalo **vacío** para que el add-on genere un secreto automáticamente en el primer arranque. Si ya tienes uno, puedes pegarlo aquí. | (vacío) |
| `ha_notify_service` | **Opcional pero recomendado.** El nombre de tu servicio de notificación push de Home Assistant. Si lo rellenas, recibirás una notificación en el móvil además de la notificación persistente en el panel lateral. | `notify.mobile_app_mi_telefono` |
| `log_level` | Nivel de detalle de los logs. | `info` (por defecto) o `debug` |

### 🪄 Configuración Automática (Recomendado)

El add-on está diseñado para que no tengas que tocar nada más que el panel de configuración:

1.  Deja el campo `totp_secret` **vacío**.
2.  Rellena el campo `ha_notify_service` con el nombre de tu servicio de notificación (por ejemplo, `notify.mobile_app_mi_telefono`). Si no lo rellenas, el add-on seguirá funcionando, pero solo mostrará el QR en el panel lateral de HA.
3.  Haz clic en **Guardar** y luego en **Iniciar**.
4.  El add-on detectará que es la primera vez, **generará un secreto TOTP automáticamente**, creará la imagen del código QR y **mostrará una notificación persistente en el panel lateral de Home Assistant** con el QR listo para escanear.
5.  Abre tu aplicación de autenticación (Aegis, Google Authenticator, Authy, etc.) y escanea el código QR desde esa notificación.
6.  ¡Listo! Ya puedes empezar a enviar comandos. En reinicios posteriores, el add-on recordará el secreto y no volverá a mostrar la notificación.

### 🔄 ¿Qué pasa si ya tengo un secreto TOTP?

Si ya tienes un secreto generado de una instalación anterior, simplemente pégalo en el campo `totp_secret` y haz clic en **Guardar**. El add-on lo usará en lugar de generar uno nuevo.

### 🛠️ Configuración Manual (Solo si es necesario)

Si por algún motivo necesitas generar el secreto manualmente (por ejemplo, porque borraste el archivo `/data/agent-secret.txt`), puedes hacerlo desde la terminal de Home Assistant:

1.  Abre una terminal (puedes usar el add-on *Advanced SSH & Web Terminal*).
2.  Ejecuta este comando:
    ```bash
    python3 -c "
    import pyotp
    secret = pyotp.random_base32()
    print(f'Secret: {secret}')
    totp = pyotp.TOTP(secret)
    print(f'URI: {totp.provisioning_uri(name=\'Angel Addon\', issuer_name=\'HomeAssistant\')}')
    "
Copia el Secret y pégalo en la configuración del add-on.

Usa la URI para generar un QR con cualquier herramienta online y escanéalo con tu app de autenticación.

✅ Verificar que el Agente está Activo
Puedes probar el agente directamente desde la terminal de Home Assistant usando curl:

bash
curl -s -X POST http://127.0.0.1:9999 \
-H 'Content-Type: application/json' \
-d '{"pin": "123456", "command": "whoami"}'


Sustituye 123456 por el PIN actual que muestra tu aplicación de autenticación. Si todo está bien, debería devolver root.

📱 Conexión con Asterisk y Linphone
Para que Asterisk pueda comunicarse con el agente, debes asegurarte de que llame al script correcto cuando reciba un mensaje SIP.

Configuración del Dialplan
En tu archivo extensions.conf de Asterisk, añade el siguiente contexto:

asterisk
[agent-handler]
exten => _.,1,NoOp(Mensaje recibido: ${MESSAGE(body)})
 same => n,System(/usr/bin/agent-wrapper.sh "${MESSAGE(body)}")
 same => n,Hangup()
(Nota: La ruta exacta del script dentro del contenedor es /usr/bin/agent-wrapper.sh).

Enviar Comandos desde Linphone
Una vez conectado, envía mensajes SIP a tu Asterisk con el siguiente formato:

text
Agent: PIN comando
Ejemplos:

Agent: 123456 uptime

Agent: 123456 df -h /

Agent: 123456 nmap -sn 192.168.1.0/24

Agent: 123456 cat /var/log/syslog | tail -20

⏱️ Comportamiento de las Respuestas
Comandos rápidos (menos de 2 minutos): La respuesta se devuelve directamente en el mensaje SIP.

Comandos lentos (más de 2 minutos): El agente envía una confirmación inmediata. Cuando el comando termina, escribe el resultado en un archivo y envía una notificación push a tu teléfono a través de Home Assistant.

Para recuperar el resultado de un comando lento, envía otro mensaje: Agent: PIN cat /tmp/agent-JOBID.txt (donde JOBID es el ID proporcionado en la notificación).

📂 Referencia de Archivos (Dentro del contenedor)
Archivo	Descripción
/usr/bin/sudo-agent.py	Servidor HTTP principal que ejecuta los comandos.
/usr/bin/agent-message.sh	Envía el trabajo, hace polling y notifica a HA.
/usr/bin/agent-wrapper.sh	Separa el proceso del shell de Asterisk (evita bloqueos).
/data/agent-secret.txt	Secreto TOTP (protegido, propiedad de root).
/config/www/totp_qr.png	Imagen del código QR generada en el primer arranque.
/var/log/sudo-agent.log	Registro completo de auditoría de comandos.
/tmp/agent-JOBID.txt	Archivo de resultado para comandos largos.
🛠 Solución de Problemas
El Add-on no arranca
Revisa los Logs del Add-on en el panel de Home Assistant. Si ves un error de "secreto no encontrado", asegúrate de haber guardado el totp_secret en la configuración (o deja que se genere automáticamente) y reinicia el Add-on.

No veo la notificación con el QR
Notificación persistente: Debería aparecer en el panel lateral de Home Assistant automáticamente en el primer arranque. Si no la ves, haz clic en la campana (🔔) en la parte superior derecha de la interfaz de HA.

Notificación push: Verifica que el servicio de notificación (ha_notify_service) sea correcto. Puedes probarlo desde Herramientas para desarrolladores > Servicios en Home Assistant.

PIN Inválido
Verifica que la hora de tu teléfono esté sincronizada automáticamente.

Asegúrate de que el secreto en la configuración del Add-on coincide exactamente con el que escaneaste.

Comandos que se quedan colgados
Los comandos que se ejecutan indefinidamente (como un apt update sin fin) pueden bloquear el hilo. El agente está diseñado para manejarlos, pero ten cuidado.

Limpieza de archivos temporales
Los archivos de resultados en /tmp no se borran solos. Puedes añadir una tarea programada en HA (o un cronjob dentro del contenedor) para borrarlos:

bash
find /tmp -name 'agent-*.txt' -mtime +1 -delete
⚠️ Limitaciones Conocidas
No uses comillas dobles " en los comandos de Agent, usa comillas simples '.

Los comandos se ejecutan sin timeout. Ten cuidado con comandos que podrían ejecutarse indefinidamente.

El historial de trabajos se almacena en memoria. Reiniciar el agente borra el historial.

📜 Créditos
Este Add-on es una adaptación para Home Assistant OS del trabajo original de @carlostkd. Puedes encontrar su repositorio original aquí: https://github.com/carlostkd/Angel.

text

### 📝 Instrucciones para añadirlo

1.  En GitHub, entra en la carpeta de tu add-on (donde está el `config.yaml`).
2.  Pulsa **"Add file"** > **"Create new file"**.
3.  Nombra el archivo exactamente **`DOCS.md`**.
4.  Pega el contenido de arriba.
5.  Haz el commit.
6.  Incrementa la versión en `config.yaml` (por ejemplo, a `2.3.8`) para forzar la actualización.
7.  En Home Assistant, recarga la tienda y actualiza el add-on. Al entrar en él, verás una nueva pestaña llamada **"Documentación"** con toda esta guía.


