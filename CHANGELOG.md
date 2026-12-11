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
