# ADR-0015 — Suscripciones con RevenueCat, verdad en el backend

**Estado:** aceptada (pendiente de verificación con cuentas reales) · **Fecha:** 2026-12-07

## Contexto
La fase 7 pide suscripciones con RevenueCat en sandbox y webhooks verificados. No hay cuentas de RevenueCat, App Store Connect ni Google Play Console, y desde este entorno no se llega a la documentación de RevenueCat (DNS bloqueado). El producto exige no fingir el éxito de un proveedor, y el registro básico no puede quedar detrás de un pago.

## Decisión
- **Qué da Premium:** sólo límites diarios más altos de IA (`AI_DAILY_LIMIT_PER_USER_PREMIUM`, 60) y coach (`COACH_DAILY_LIMIT_PER_USER_PREMIUM`, 60). Registrar comidas, agua y peso, las recetas, el plan, los hábitos, la exportación y las derivaciones de seguridad son siempre gratis.
- **El backend es la fuente de verdad.** La app nunca decide si hay Premium; lee `GET /v1/billing/subscription` (`plan`, estado, límites, `purchasesEnabled`, entorno). Los cupos de IA y coach leen el plan con `BillingService.limitsFor`.
- **Webhook** `POST /v1/billing/revenuecat/webhook` (público):
  - Se autentica con el secreto compartido que RevenueCat envía como `Authorization`, en `REVENUECAT_WEBHOOK_AUTH` (≥ 32 caracteres, desde el secret manager). La comparación es en tiempo constante (sobre SHA-256) y se hace **antes** de leer el body. Sin secreto configurado responde 503 `BILLING_NOT_CONFIGURED`.
  - Es idempotente por id de evento (tabla `BillingEvent`, clave primaria). Un reintento responde `duplicate`.
  - Responde 200 a todo evento bien formado, también a los ignorados, para que RevenueCat deje de reintentar. Cada resultado queda registrado: `applied`, `recorded`, `test`, `ignored_environment`, `ignored_entitlement`, `ignored_type`, `unknown_user`, `stale`, `invalid`.
  - Ignora los eventos del otro entorno (`BILLING_ENVIRONMENT=sandbox` por defecto) y de otros entitlements (`REVENUECAT_ENTITLEMENT_ID=premium`).
  - El usuario es el `app_user_id`, `original_app_user_id` o un alias con forma de UUID que exista: la app inicia sesión en RevenueCat con el id de cuenta. Los ids anónimos no se asocian.
  - **Orden:** el estado guarda `lastEventAt` y un evento más viejo es `stale`, así un EXPIRATION atrasado no deshace un RENEWAL.
  - Transiciones:
    - `INITIAL_PURCHASE`, `RENEWAL`, `UNCANCELLATION`, `SUBSCRIPTION_EXTENDED`, `TEMPORARY_ENTITLEMENT_GRANT`, `REFUND_REVERSED`: acceso hasta `expiration_at_ms`. `NON_RENEWING_PURCHASE` puede no tener vencimiento (vitalicio); otro otorgamiento sin vencimiento es `invalid`.
    - `CANCELLATION`: no renueva y conserva el acceso hasta el vencimiento. Un reembolso trae el vencimiento al momento del reembolso.
    - `EXPIRATION`: termina el acceso.
    - `BILLING_ISSUE`: marca el problema y mantiene el acceso durante el período de gracia.
    - `PRODUCT_CHANGE` y `SUBSCRIPTION_PAUSED`: sólo se registran.
    - `TRANSFER`: revoca de inmediato el acceso a los dueños anteriores.
  - Lógica pura en `revenuecat.ts`, con tests unitarios de cada transición y e2e con eventos sintéticos.
- **Mobile:** `purchases_flutter` 12.1.0 detrás de `PurchasesGateway`.
  - Las claves públicas del SDK se pasan con `--dart-define=REVENUECAT_APPLE_KEY` / `REVENUECAT_GOOGLE_KEY`. Sin clave, la app muestra el plan y "Las compras no están disponibles en esta versión", sin botones de compra.
  - Después de una compra o restauración, la app consulta al backend hasta 6 veces cada 2 s. Si el webhook no llegó, muestra "en proceso" y nunca Premium.
  - El aviso de "Eliminar cuenta" recuerda cancelar la suscripción en la tienda.
- Se registran los eventos procesados, sólo con metadatos. La suscripción y sus eventos se borran con la cuenta.

## Consecuencias / pendientes
- **Formato sin verificar contra la documentación oficial** (inaccesible desde el entorno). El parser es tolerante (campos y tipos desconocidos pasan). Antes de habilitar: enviar el evento TEST desde el dashboard en sandbox y una compra sandbox real por tienda.
- `TRANSFER` no otorga acceso al nuevo dueño hasta el próximo evento con vencimiento. Lo recomendable es sincronizar con la API REST de RevenueCat (`GET /subscribers`) tras cada webhook o al restaurar. Requiere la clave secreta; queda pendiente.
- Borrar la cuenta no elimina al cliente en RevenueCat (requiere la API REST con clave secreta) ni cancela la suscripción en la tienda (sólo la persona puede).
- Precios y productos se configuran en RevenueCat y las tiendas. La app muestra el precio que da la tienda, nunca uno inventado.
