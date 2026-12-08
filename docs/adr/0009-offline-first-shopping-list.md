# ADR-0009 — Lista de compras offline-first

**Estado:** aceptada · **Fecha:** 2026-12-07

## Contexto
La lista de compras se usa en el supermercado, donde la conexión es mala. El diario ya tiene un outbox FIFO idempotente (`clientId`) pero sólo para altas; la lista necesita también editar, marcar y borrar sin conexión, y sumar ingredientes de recetas (cantidades calculadas en el backend, ADR-0003).

## Decisión
- **Backend:** el `id` del ítem lo genera el dispositivo. `PUT /v1/shopping-list/items/{id}` es un upsert de estado completo (idempotente), `DELETE` es idempotente (inexistente/ajeno = no-op), `POST /from-recipes` se aplica una vez por `requestId` (tabla `ShoppingRequest`). Ítems de recetas: gramos escalados por porciones y sumados por alimento en decimal; se fusionan con un ítem **pendiente** del mismo alimento; un ítem sin cantidad sigue sin cantidad (desconocido ≠ 0). Tope 300 ítems.
- **Mobile:** la UI observa una copia local (`CachedDocuments`, Drift v2). Cada cambio escribe la copia **y** encola la request en el outbox en **una transacción**. El sync hace flush de las operaciones de compras y reemplaza la copia con el `GET` del servidor sólo si, dentro de otra transacción, **no queda ninguna operación pendiente**: una respuesta del servidor nunca pisa cambios que aún no vio. Operaciones rechazadas definitivamente (4xx) se descartan, se resincroniza y se avisa.
- El outbox gana tipos (`shoppingPut`, `shoppingDelete`) y filtro por tipos: diario y compras sincronizan y cuentan pendientes por separado.
- "Sumar recetas" requiere conexión (el cálculo es del backend) y primero empuja los cambios locales para que la fusión vea el estado real.

## Consecuencias
- Última escritura gana entre dispositivos (sin CRDT); aceptable para una lista personal.
- Sin anidar ni compartir listas (v1).
