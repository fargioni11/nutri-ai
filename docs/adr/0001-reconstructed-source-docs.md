# ADR-0001: Documentos fuente reconstruidos
- Estado: aceptado · 2026-12-07
- Contexto: la sesión recibió sólo CLAUDE.md, PROMPT-MAESTRO.md, README, .mcp.json y .gitignore del kit. No existían `docs/*`, `.claude/{agents,skills,rules}` ni `ai/prompts`.
- Decisión: reconstruir PRODUCT/ARCHITECTURE/AI/SECURITY/ROADMAP/STATUS y la configuración `.claude/` a partir de PROMPT-MAESTRO.md, priorizando seguridad y datos verificables. El README original del kit se conserva como `docs-kit-README.md`.
- Consecuencia: si el propietario tiene los originales, deben compararse y prevalecen sus decisiones explícitas; registrar diferencias en un nuevo ADR.
