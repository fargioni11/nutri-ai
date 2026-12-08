---
name: continue-project
description: Retoma el desarrollo de Nutri AI desde docs/STATUS.md con la puerta de calidad.
---
1. Leé CLAUDE.md, docs/STATUS.md (sección "Próxima tarea") y docs/ROADMAP.md.
2. Restaurá el entorno: PostgreSQL (`pg_ctlcluster 16 main start` o `docker compose up -d db`), `pnpm install`, `cp apps/api/.env.example apps/api/.env` si falta, `pnpm --filter api db:migrate && pnpm --filter api build && pnpm --filter api db:seed`.
3. Ejecutá `scripts/quality.sh all` y comparalo con los resultados registrados en STATUS antes de cambiar nada.
4. Implementá la próxima tarea como slice vertical, con tests; corré la puerta de calidad.
5. Actualizá docs/STATUS.md (fecha, comandos y resultados reales, decisiones, deuda, bloqueos, próxima tarea exacta).
