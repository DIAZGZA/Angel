<div align="center">
  <img src="angel.png" alt="Angel Add-on Logo" width="200">
  <h1>🛡 Angel Sudo Agent</h1>
  <p><b>Ejecución segura de comandos Root vía SIP con autenticación TOTP</b></p>
  
  [![Add-on](https://img.shields.io/badge/Home%20Assistant-Add--on-blue?style=for-the-badge&logo=home-assistant)](https://github.com/DIAZGZA/Angel)
  [![License](https://img.shields.io/badge/License-Open%20Source-green?style=for-the-badge)](LICENSE)
</div>

> **Créditos y Agradecimientos:** 
> Este Add-on es una adaptación y empaquetado para Home Assistant OS del excelente trabajo original de **[@carlostkd](https://github.com/carlostkd)**. Puedes encontrar su repositorio original aquí: [https://github.com/carlostkd/Angel](https://github.com/carlostkd/Angel). ¡Gracias por sentar las bases de este proyecto!

---

**Angel** es un Add-on para Home Assistant OS (HAOS) que actúa como un servidor HTTP ligero y seguro. Permite a tu sistema Home Assistant y a tu centralita Asterisk ejecutar comandos privilegiados (como *root*) de forma remota y segura, utilizando mensajes SIP y autenticación de doble factor (TOTP).

Cada comando requiere un **PIN de 6 dígitos** generado por tu aplicación de autenticación (como Aegis, Google Authenticator o Authy) que expira cada 30 segundos, garantizando que nadie pueda reutilizar un comando interceptado.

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
