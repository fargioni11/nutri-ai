# ADR-0004: zod como fuente única de validación y de esquema OpenAPI
- Estado: aceptado · 2026-12-07
- Decisión: esquemas zod validan requests (`ZodPipe`) y generan JSON Schema para Swagger (`z.toJSONSchema`, target openapi-3.0). Los tests e2e parsean respuestas con los mismos esquemas (pruebas de contrato).
- Alternativa descartada: class-validator + DTOs duplicados.
