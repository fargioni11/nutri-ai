# Nutri AI — instrucciones persistentes

- Producto original de bienestar adulto iOS/Android. Español primero; código en inglés. Leé `docs/STATUS.md` al iniciar y `docs/ROADMAP.md` antes de cada fase.
- Fuente de verdad: `docs/PRODUCT.md`, `docs/ARCHITECTURE.md`, `docs/AI.md`, `docs/SECURITY.md`. Si hay contradicciones, priorizá seguridad, datos verificables y decisiones explícitas del propietario; registrá un ADR.
- Stack: Flutter/Dart + Riverpod/GoRouter/Drift, NestJS/TypeScript + PostgreSQL/Prisma; contratos OpenAPI; monolito modular. No elijas versiones sin verificar compatibilidad. Preferí docs oficiales; Context7 para ejemplos de versión, Dart MCP para diagnóstico cuando estén disponibles.
- Implementá slices verticales, código tipado y testeable, contratos explícitos. No dupliques reglas de negocio; cantidades y nutrientes se calculan en backend. No crees abstracciones especulativas.
- Usá agentes para tareas acotadas con ownership disjunto. Revisá cambios y pruebas; no aceptes afirmaciones sin evidencia. No ocultes fallos ni deshabilites tests.
- Secrets sólo en configuración local/secret manager; no leas ni imprimas credenciales reales, no envíes datos de salud a MCP, no expongas fotos ni prompts en logs. Ninguna acción remota, compra, deploy, publicación o destrucción sin autorización explícita.
- Modo demo sin proveedores externos, fixtures sintéticos identificados; jamás fingir éxito de un proveedor. Modelo IA no autoritativo para calorías, diagnóstico o alergias. Confirmación humana antes de registrar estimaciones.
- Cada tarea: plan → implementar → format/lint/typecheck/test → revisar diff → actualizar STATUS. Si no hay herramientas, documentá qué no se ejecutó. No hagas commits/push salvo pedido; no modifiques archivos ajenos.
- Consultá `.claude/rules/` y skills. Conservá en compactación: fase, archivos modificados, resultados de tests, restricciones, bloqueos, próxima tarea.

## Estado del entorno (actualizado 2026-12-07)
- Monorepo: `apps/api` (NestJS 12/Prisma 7, Node 24 LTS), `apps/mobile` (Flutter 3.50.2), `packages/contracts/openapi.json`, `ai/prompts` versionados. Docs reconstruidos (ADR-0001).
- Puerta de calidad: `scripts/quality.sh [api|mobile|all]`. Retomar con `/continue-project`.
- En el contenedor cloud: Node 24 en `/opt/sdk/node-v24.23.0-linux-x64/bin`, Flutter en `/opt/sdk/flutter/bin`, PostgreSQL local con `pg_ctlcluster 16 main start`.
- Red: USDA FDC y Open Food Facts bloqueados; Context7 no alcanzable. Mock por defecto para IA y auth local.
