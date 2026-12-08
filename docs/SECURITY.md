# Seguridad y privacidad

## Controles implementados (verificados por tests salvo indicación)
- Contraseñas argon2id (19 MiB, t=2, p=1 — línea base OWASP); igualación de tiempos en login para evitar enumeración.
- JWT de acceso HS256 de 15 min con `iss`/`aud`; refresh tokens opacos (32 bytes) guardados como SHA-256, rotación atómica y **revocación de familia ante reuso**.
- Guard global: todo requiere auth salvo `@Public`. Usuario borrado ⇒ token inválido.
- Aislamiento por usuario en todas las consultas (`userId` en el `where`); tests de acceso cruzado (diario, alimentos propios).
- Validación estricta (zod) de body/params/query; límites físicos de nutrientes; errores RFC 9457 sin stack ni detalles internos.
- SQL parametrizado (incluida la búsqueda raw); comodines LIKE escapados.
- Helmet, CORS cerrado por defecto (apps nativas no lo necesitan), body JSON ≤100 kB, imágenes ≤5 MB.
- Rate limiting general y de credenciales (test 429).
- Logs: nunca bodies, imágenes, prompts ni salidas de IA.
- Borrado de cuenta: hard delete en cascada (perfil, diario, alimentos propios, pesos, tokens, metadatos IA).
- Secretos sólo por entorno; `.env*` ignorado; `.env.example` sin valores reales; config falla sin eco de valores.
- Mobile: tokens en almacenamiento seguro del SO.
- Mobile, permisos mínimos y a demanda: cámara (barcode/foto), micrófono + reconocimiento de voz (dictado) se piden sólo al tocar el botón correspondiente; no se declaran permisos Bluetooth. Fotos reducidas en el dispositivo y no persistidas; el dictado no graba ni envía audio a nuestro backend (sólo el texto revisado por la persona).
- Mobile, recordatorios locales (ADR-0012): opt-in con permiso pedido al activar; avisos sin calorías ni datos de salud (visibles en pantalla bloqueada); configuración sólo en el dispositivo; payload limitado al tipo y mapeado a rutas fijas; se cancelan al cerrar sesión o borrar la cuenta; sin permiso de alarmas exactas.
- Coach IA (ADR-0013): derivación determinista antes del modelo (TCA, embarazo/lactancia, médico, urgencia, crisis) con recursos fijos; filtro de salida contra calorías, prescripción y lenguaje moralizante; datos de usuario delimitados y saneados contra inyección; conversación no persistida (ni servidor ni dispositivo); sólo metadatos en `AiAnalysis`; sin logs de mensajes ni de la categoría derivada; memoria opt-in con consentimiento versionado, rechazo de datos de salud, borrado individual/total y borrado al desactivar o al eliminar la cuenta (cascada); cupo diario con advisory lock y throttle IA.
- Exportación (ADR-0014): sólo datos propios (aislamiento por `userId`, verificado en e2e con otra cuenta), sin hash/tokens/internos, `Cache-Control: no-store`, sin copia en el servidor, límite 3/min; la app avisa que el archivo contiene datos de salud y valida el nombre de archivo recibido.
- Webhook de pagos (ADR-0015): secreto compartido comparado en tiempo constante antes de parsear el body; tokens de usuario no sirven; idempotencia por id de evento; eventos de otro entorno o entitlement ignorados; el plan lo decide el servidor (la app no puede otorgarse Premium); registro sólo de metadatos, borrado con la cuenta.
- Salud (ADR-0016): un único permiso de lectura (peso), pedido al tocar; sin escritura ni lectura en segundo plano; importación con confirmación y origen trazable.

## Revisión de seguridad interna (2026-12-07)
Corregidos con test de regresión: bypass concurrente del cupo diario de IA (reserva atómica con advisory lock), reuso concurrente de refresh token (revoca la familia), throttle específico de IA (antes de bufferizar uploads), variantes del delimitador de prompt, `/v1/health` ahora con throttle, montos menores a la resolución de almacenamiento, provisión Supabase exige `email_verified`.

Abiertos (deuda registrada):
- **M** Borrado de cuenta con Supabase no elimina la identidad remota (requiere Admin API + credenciales); `DELETE /v1/me` sin reautenticación (cambio de contrato con mobile: pedir contraseña o token reciente).
- **M** Rate limit por IP: con CGNAT móvil puede afectar refresh legítimos; falta límite por cuenta/email en login y por familia en refresh.
- **B** `register` revela si un email existe (409); mitigar con verificación por email y respuesta genérica.

## Pendientes antes de producción
- Revisión de seguridad externa / pentest; política de retención y backups cifrados.
- Supabase y proveedores IA: verificar con credenciales reales en staging.
- Pagos: verificar el formato del webhook con el evento TEST de RevenueCat y compras sandbox; rotación del secreto del webhook; sincronización con la API REST de RevenueCat.
- Salud: declaraciones de uso de datos de salud en Play Console / App Store; política de privacidad accesible desde el rationale de Health Connect.
- Coach: revisión profesional (salud mental / nutrición) de léxicos y textos de derivación; eval contra el modelo real; red-teaming de inyección con el modelo real.
- Rotación de `JWT_ACCESS_SECRET` (soporte multi-clave) y secret manager.
- Revisión legal de términos y privacidad (`docs/legal/*` son borradores).
- Dictado por voz: el reconocedor del SO puede enviar audio a Apple/Google (se informa en pantalla). Decisión del propietario pendiente: exigir reconocimiento en el dispositivo (`onDevice`) donde exista, a costa de disponibilidad.
- Certificate pinning (evaluar), detección de root/jailbreak (evaluar costo/beneficio).

## Reporte de vulnerabilidades
Pendiente definir canal (requiere decisión del propietario).
