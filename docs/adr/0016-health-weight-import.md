# ADR-0016 — Importación de peso desde Apple Salud / Health Connect

**Estado:** aceptada (sin prueba en dispositivo) · **Fecha:** 2026-12-07

## Contexto
La fase 7 pide HealthKit / Health Connect con opt-in y permisos mínimos. Leer o escribir datos de salud tiene revisión estricta en las tiendas y alto impacto en la privacidad. El caso concreto que suma valor sin duplicar reglas es no cargar dos veces el peso que la persona ya registra con una balanza o con otra app.

## Decisión
- **Un solo permiso: leer el peso** (`HealthDataType.WEIGHT`, acceso READ; Android `android.permission.health.READ_WEIGHT`; iOS `NSHealthShareUsageDescription`). No se escribe nada en Salud ni se leen otros tipos (pasos, calorías, sueño).
- **Opt-in por acción:** no hay sincronización en segundo plano. La pantalla "Importar peso desde Salud" (desde Peso o Ajustes) pide el permiso recién al tocar "Leer pesos". Lee los últimos 30 días (lo que Health Connect permite sin el permiso de historial), toma la última medición de cada día local, redondea a 0,01 kg y descarta valores fuera de 35–300 kg.
- **Confirmación humana:** se muestra la lista. Los días sin peso en la app vienen marcados; los que ya tienen otro valor en la app aparecen sin marcar, con "Reemplaza X kg", y sólo se pisan si la persona los elige. Los días iguales se omiten.
- **Trazabilidad:** `WeightEntry.source` (`manual` | `health`) en el backend, en el contrato (`PUT /v1/weights/{date}` acepta `source`), en la exportación y en la lista de peso ("De Salud").
- iOS no informa si se negó la lectura: una lectura vacía muestra cómo habilitar el acceso en Ajustes › Salud. En Android, si Health Connect falta o hay que actualizarlo, se ofrece abrir Google Play.
- Paquete `health` 14.0.0 detrás de `HealthGateway`, con un fake en los tests.
- Nativo:
  - Android: `MainActivity` pasa a `FlutterFragmentActivity` (requisito del plugin para pedir permisos); `compileSdk ≥ 37` y `minSdk ≥ 26`; `queries` de Health Connect y el intent de rationale; `activity-alias` `ViewPermissionUsageActivity`.
  - iOS: `Runner.entitlements` con HealthKit y `CODE_SIGN_ENTITLEMENTS` en el target Runner.

## Consecuencias / pendientes
- Sin build nativo ni dispositivo real: falta verificar el flujo de permisos, el entitlement (que en Xcode se suele agregar como capability) y el `activity-alias`. Este último apunta a `MainActivity`, que todavía no abre la política de privacidad, algo que Google Play puede exigir.
- La declaración de uso de datos de salud en las tiendas (Play Console y App Store) queda para la fase 8.
- Escribir agua o comidas en Salud, o leer pasos para el hábito de movimiento, quedan como posibles extensiones. Cada una necesita su propio permiso y su revisión.
