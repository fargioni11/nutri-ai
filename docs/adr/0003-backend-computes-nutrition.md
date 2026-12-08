# ADR-0003: Nutrición calculada sólo en backend, decimal, con snapshot
- Estado: aceptado · 2026-12-07
- Decisión: toda cantidad/nutriente se calcula en backend con decimal.js (Prisma Decimal), half-up; `null` = desconocido y se propaga; los totales suman lo conocido y exponen `unknown`. Cada entrada del diario guarda snapshot de gramos y nutrientes.
- Motivo: evitar errores de coma flotante, reglas duplicadas en clientes y que un dato faltante parezca cero; auditabilidad.
