# ADR-0008 — Recetas como alimentos derivados

**Estado:** aceptado · 2026-12-07

## Contexto
Fase 5 pide recetas editables con rendimiento crudo/cocido calculado en backend, y registrarlas en el diario sin duplicar reglas nutricionales (ADR-0003).

## Decisión
1. Una receta (`Recipe` + `RecipeIngredient`) **materializa un `Food` privado** (`sourceCode = RECIPE`, `state = prepared`, `ownerId` = autor) con nutrientes por 100 g y una porción "1 porción" = peso final / porciones. El diario no cambia: se registra ese `Food` con `POST /v1/diary/entries` (`origin: recipe`) y cada entrada guarda su **snapshot**, así editar la receta no reescribe el historial.
2. **Rendimiento:** peso final = `cookedWeightG` (si la persona pesa la olla) o la suma de ingredientes crudos. Nutrientes por 100 g = total / peso final × 100. `cookedWeightG` debe estar entre 0,1× y 4× el peso crudo (evaporación / absorción de agua); fuera de rango ⇒ 422 `YIELD_OUT_OF_RANGE`.
3. **Desconocidos (conservador):** si **algún** ingrediente no informa un nutriente, el `Food` derivado lo guarda como `null` (desconocido) — un valor parcial perdería la marca de subestimación al registrarse en el diario. El detalle de la receta expone además la suma conocida y `unknown[n]` (ingredientes sin dato) para que la persona entienda y corrija.
4. **Sin recetas anidadas en v1:** un ingrediente no puede ser otra receta (422 `NESTED_RECIPE`): evita ciclos y nutrientes desactualizados en cascada.
5. **Borrar una receta** elimina receta e ingredientes y **archiva** su `Food` (`archived = true`): desaparece de búsquedas/IA/barcode, pero las entradas históricas del diario siguen resolviendo.
6. Ingredientes: alimentos visibles para la persona (catálogo público o propios), 1–50 ítems, 0,01–5000 g cada uno; porciones 1–50; peso final ≤ 20 kg.

7. Integridad: `RecipeIngredient.food` es `NO ACTION` (no se puede borrar un alimento usado en una receta). Como Postgres no ordena bien la doble cascada desde `User`, el borrado de cuenta elimina primero las recetas en la misma transacción (verificado por e2e).

## Consecuencias
- Reutiliza búsqueda, detalle, porciones, snapshots y offline del cliente sin código nuevo de diario.
- Una receta con un ingrediente de dato incompleto muestra "—" en ese nutriente hasta reemplazarlo: honesto, pero puede sorprender; la UI lo explica.
- Si en el futuro se permiten recetas anidadas habrá que recalcular dependientes (grafo) y detectar ciclos.
