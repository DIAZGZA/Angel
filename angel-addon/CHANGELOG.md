## 2.3.7
- **Corregido:** Solucionado el error `ModuleNotFoundError: No module named 'PIL'` que impedía la generación de la imagen del código QR.
- **Añadido:** Dependencia `Pillow` al `Dockerfile` para permitir que la librería `qrcode` genere imágenes PNG de forma nativa.

## 2.3.6
- **Mejorado:** La notificación de configuración inicial ahora se muestra como una **notificación persistente en el panel lateral de Home Assistant**, incluyendo el código QR visible directamente en la interfaz.
- **Añadido:** Generación local de la imagen del código QR, guardada en `/config/www/totp_qr.png`, para evitar dependencias de servicios externos.
- **Mantenido:** La notificación push al móvil sigue siendo opcional (si se configura `ha_notify_service`), mostrando tanto el QR como el secreto en texto.
## 2.3.5

- **Corregido:** Solucionado definitivamente el error `ERROR: Unable to access the API, forbidden`.
- **Cambiado:** Modificado el shebang de `run.sh` a `#!/usr/bin/with-contenv bashio` para garantizar que la variable de entorno `SUPERVISOR_TOKEN` esté disponible al llamar a la API de Home Assistant.
- **Mejorado:** Ahora la notificación con el código QR de configuración inicial se envía correctamente en el primer arranque.

## 2.3.4
- **Corregido:** Solucionado el error `ERROR: Unable to access the API, forbidden` que impedía el envío de notificaciones.
- **Añadido:** Nuevos permisos `hassio_api: true` y `hassio_role: admin` en el `config.yaml` para permitir la comunicación con la API del Supervisor de Home Assistant.

## 2.3.2
- **Corregido:** Error de sintaxis en la primera línea de `run.sh` (faltaba la barra en `#!/usr/bin/env bashio`) que impedía la ejecución correcta de los comandos `bashio::config` y `bashio::log`.
- **Corregido:** Solucionado el error `ERROR: Unable to access the API, forbidden` añadiendo el permiso `homeassistant_api: true` en el `config.yaml`.
- **Mejorado:** La generación automática del código QR y el envío de notificaciones a Home Assistant ahora funcionan correctamente en el primer arranque.

## 2.0.0
- Añadida generación automática del secreto TOTP en el primer arranque.
- Envío automático de notificación con el código QR a Home Assistant.
- Mejoras en la lectura de variables de entorno en los scripts.

## 1.0.0
- Versión inicial del Add-on.
