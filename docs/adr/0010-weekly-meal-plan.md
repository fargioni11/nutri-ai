# ADR-0010 — Plan semanal derivado y registrable

**Estado:** aceptada · **Fecha:** 2026-12-07

## Contexto
La fase 5 pide planes de comidas. Debe respetar que cantidades y nutrientes se calculan en el backend (ADR-0003), que desconocido ≠ 0, convivir con recetas editables (ADR-0008) y alimentar la lista de compras (ADR-0009) sin duplicar reglas.

## Decisión
- `PlanEntry` por usuario: fecha, comida, alimento (incluye alimentos-receta) y cantidad en gramos **o** porción × cantidad. El `id` lo genera el dispositivo: `PUT` idempotente de estado completo, `DELETE` idempotente.
- **Sin snapshot**: gramos y nutrientes se derivan al leer con los datos actuales (es un plan a futuro). Si la entrada es por porción y la receta cambia su porción, el plan refleja el cambio. Se guarda también el gramaje resuelto como respaldo si la porción desaparece.
- **Registrar** reutiliza `DiaryService.create` con `origin: plan` y `clientId = id del plan`: idempotente sin columnas extra; "registrado" se calcula buscando ese `clientId` en el diario (si el usuario borra la entrada del diario, vuelve a figurar como no registrada). Las reglas de fecha del diario aplican (no se registra el futuro).
- **Lista de compras del plan**: ítems no registrados del rango; una receta se expande a ingredientes escalados por gramos planificados / peso final (cocido o suma cruda); el resto se compra tal cual. La fusión con la lista se extrajo a `ShoppingService.mergeTotals`, compartida con `from-recipes` (una vez por `requestId`).
- Ventana −31…+120 días (zona horaria del perfil), máx. 40 ítems por día, rango de lectura 1–14 días. No se planifican alimentos archivados.
- Mobile: plan **online** (se planifica con anticipación); nueva pestaña "Plan" en la navegación principal.

## Consecuencias
- Editar un alimento del catálogo cambia el plan futuro (deseado) pero no lo ya registrado (snapshot del diario).
- Sin copiar semana, plantillas ni planes generados por IA (posibles slices futuros; la IA seguiría sin aportar nutrientes).
