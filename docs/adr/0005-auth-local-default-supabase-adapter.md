# ADR-0005: Auth local por defecto, Supabase detrás de configuración
- Estado: aceptado · 2026-12-07
- Contexto: sin cuenta Supabase; el modo demo no debe depender de proveedores externos.
- Decisión: `AUTH_PROVIDER=local` (argon2id, JWT 15 min, refresh opaco rotativo con detección de reuso). `AUTH_PROVIDER=supabase` verifica JWT por JWKS y requiere `POST /v1/auth/provision` (confirmación 18+ y términos) antes de usar la API.
- Pendiente: verificación contra un proyecto Supabase real (requiere autorización y credenciales).
