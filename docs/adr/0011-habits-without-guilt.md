# ADR-0011 — Hábitos sin culpa: metas semanales flexibles

**Estado:** aceptada · **Fecha:** 2026-12-07

## Contexto
La fase 5 pide hábitos y PRODUCT exige "hábitos sin culpa": sin colores de error por exceder objetivos ni lenguaje moralizante. Las rachas diarias clásicas castigan un día perdido (se "rompe" la racha) y empujan a la restricción. Además, desconocido ≠ 0 y los nutrientes se calculan en el backend (ADR-0003).

## Decisión
- **Catálogo cerrado de hábitos positivos** (`HabitKind`): `log_day` (registrar algo), `water` (agua ≥ objetivo), `fiber` (fibra ≥ objetivo), `vegetables` y `movement` (manuales). **No hay hábitos de restricción** (p. ej. "no pasarse de calorías"): exceder un objetivo nunca es un fallo.
- **Meta semanal flexible** en vez de racha: "N de 7 días" (`targetDays` 1–7, valores por defecto moderados). Cada semana empieza de cero; no hay contador de racha que se pierda.
- Derivados del diario/hidratación en el backend (`dayStatus`): `done`, `not_done`, `pending` (hoy, aún sin cumplir), `upcoming` (futuro) y **`no_data`** cuando la fibra conocida no alcanza y algún alimento del día no informa fibra (desconocido ≠ 0: no se afirma que no se cumplió).
- Hábitos que dependen de objetivos (agua/fibra) sólo están `available` con perfil completo; configurarlos sin objetivos ⇒ 422 `HABIT_UNAVAILABLE`.
- Check-ins manuales sólo para `vegetables`/`movement` (422 `HABIT_NOT_MANUAL`), `PUT`/`DELETE` idempotentes por fecha, no en el futuro y hasta 31 días atrás.
- UI: paleta neutra (sin rojo/error), días no cumplidos con contorno neutro, textos informativos ("2 de 4 días esta semana"), sin felicitaciones exageradas ni reproches; cada día expone su estado por semántica para lectores de pantalla.

## Consecuencias
- Recordatorios (push FCM/APNs) quedan para otro slice: requieren credenciales del propietario; los locales pueden avanzar sin ellas.
- Sin hábitos personalizados de texto libre en v1 (evita contenido moralizante o riesgoso sin revisión).
- Requiere conexión (lectura derivada en servidor); sin cola offline para check-ins.
