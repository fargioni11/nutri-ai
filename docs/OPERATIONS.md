# Operación: staging, publicación, rollback y soporte

> Nada de esto se ejecutó contra infraestructura real (requiere autorización y cuentas).

## Staging (propuesto)
1. PostgreSQL gestionado 16 con backups diarios cifrados y PITR.
2. Imagen `apps/api/Dockerfile` (verificada localmente: arranca, `/docs` oculto en producción, usuario no-root).
3. Release: `npx prisma migrate deploy` como paso previo separado (migraciones aditivas; nunca destructivas en el mismo release que el código que deja de usarlas).
4. Secrets en secret manager: `DATABASE_URL`, `JWT_ACCESS_SECRET`, claves IA, Supabase.
5. `TRUST_PROXY=true` detrás de un balanceador; `CORS_ORIGINS` sólo si hay cliente web.

## Mobile
- Android: `flutter build appbundle --release --dart-define=API_BASE_URL=https://…` con keystore fuera del repo (`*.jks` ignorado). Internal testing track primero.
- iOS: requiere macOS/Xcode o CI macOS, cuenta Apple Developer, TestFlight.
- Fichas de store: declarar datos de salud, edad 18+, sin publicidad basada en salud; revisar políticas de apps de salud de Google Play y App Store.

## Rollback
- API: redeploy de la imagen anterior (tags inmutables). Migraciones son aditivas ⇒ el código anterior sigue siendo compatible.
- Mobile: no hay rollback; usar feature flags del backend (`/v1/health` expone proveedores) y versiones mínimas soportadas.
- Proveedor IA con fallas: `AI_PROVIDER=mock` deja el registro manual operativo; la UI muestra que es simulado.

## Soporte
- Logs sin datos de salud; correlacionar por códigos de error estables (`code` en problem+json).
- Solicitudes de borrado: `DELETE /v1/me` (cascada completa).
