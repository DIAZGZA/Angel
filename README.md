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