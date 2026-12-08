# ADR-0012 — Recordatorios locales en el dispositivo, sin culpa

**Estado:** aceptada · **Fecha:** 2026-12-07

## Contexto
La fase 5 pide recordatorios. Para el push remoto (FCM/APNs) hacen falta credenciales del propietario (Firebase, clave APNs), que hoy no están. Además, un recordatorio no debe exponer datos de salud en la pantalla bloqueada, no debe insistir con algo ya hecho y debe respetar "hábitos sin culpa" (ADR-0011).

## Decisión
- **Notificaciones locales** con `flutter_local_notifications` 23.0.4 (+ `timezone` 0.11.2). No hay backend ni endpoint: la configuración vive en el almacén de ajustes del dispositivo (`reminder.<tipo>` = `on|HH:MM`), así que ningún dato sale del teléfono.
- **Catálogo cerrado**: desayuno, almuerzo, cena, agua y hábitos del día, uno por tipo con horario configurable. Todos **apagados por defecto**. Activar uno pide el permiso del SO en ese momento; si se niega, el recordatorio queda apagado y se ofrece abrir los ajustes del teléfono.
- **No recordar lo ya hecho**: se programan avisos **puntuales para hoy y los 6 días siguientes**, no un aviso diario repetido. Se re-planifican al cambiar ajustes o idioma, al volver la app al frente y cuando cambia el resumen de hoy (registro de comida o agua). Si la comida ya está registrada, o el agua del día alcanzó un objetivo conocido, se omite el aviso de hoy. Si el día no se puede leer, se avisa igual (desconocido ≠ hecho). 5 tipos × 7 días quedan por debajo del límite de 64 avisos pendientes de iOS.
- **Textos genéricos, invitación y no reproche** ("Cuando puedas, ¿registramos el almuerzo?"). Sin calorías, cantidades ni otros datos de salud (pueden verse con el teléfono bloqueado). Se generan en el idioma de la app al programar.
- Un toque sólo lleva el **nombre del tipo** como payload, que se traduce a una ruta fija de la app (nunca una ruta libre). Se abre desde la raíz de la app una vez restaurada la sesión, tanto con la app abierta como desde el arranque.
- Al cerrar sesión o borrar la cuenta se cancelan todos los avisos pendientes (dispositivos compartidos).
- Android: programación **inexacta** (`inexactAllowWhileIdle`), sin pedir el permiso de alarmas exactas; `RECEIVE_BOOT_COMPLETED` y receivers del plugin para reprogramar tras reinicio o actualización; desugaring habilitado (requisito del plugin). iOS: delegado de `UNUserNotificationCenter` en `AppDelegate`.
- **Push remoto (FCM/APNs) no se implementa** y no se deja un adaptador vacío: sin credenciales no se puede probar y sería código especulativo.

## Consecuencias
- Si la persona no abre la app durante 7 días, los avisos se agotan hasta la próxima apertura. Es aceptable: no insistir con alguien que dejó de usar la app.
- Los avisos pueden llegar con unos minutos de demora en Android. La pantalla lo aclara.
- Sin build nativo ni dispositivo en el entorno: manifest, gradle y AppDelegate quedan sin verificar en un dispositivo real.
