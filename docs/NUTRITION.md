# Reglas nutricionales — REQUIEREN REVISIÓN PROFESIONAL

Implementación: `apps/api/src/modules/me/targets.calculator.ts` (método `mifflin_st_jeor_v1`) y `nutrition/nutrients.ts`.

## Objetivos diarios
- Gasto basal: Mifflin-St Jeor (Mifflin et al., 1990).
- Factores de actividad: 1.2 / 1.375 / 1.55 / 1.725 / 1.9.
- Pérdida: 0.25 o 0.5 kg/sem ⇒ déficit `rate × 7700 / 7` kcal/día, **tope 20% del gasto total**.
- Ganancia: máx. 0.25 kg/sem, superávit tope 10%.
- **Piso energético**: máx(1200 mujeres / 1500 varones, gasto basal) ⇒ `ENERGY_FLOOR_APPLIED`.
- IMC < 18.5 ⇒ objetivo de pérdida cambiado a mantener + `CONSULT_PROFESSIONAL`; IMC ≥ 40 o edad ≥ 65 ⇒ `CONSULT_PROFESSIONAL`.
- Proteína: 1.2 g/kg (mantener) o 1.6 g/kg (perder/ganar) sobre peso de referencia mín(peso, peso a IMC 27); tope 35% de energía.
- Grasas 30% de energía; carbohidratos = resto.
- Fibra: 14 g/1000 kcal (referencia IOM).
- Agua de bebidas: 1600 ml mujeres / 2000 ml varones (EFSA ingesta adecuada total menos ~20% aportado por alimentos).
- Menores de 18: rechazado (422 `UNDERAGE`).

## Aritmética
Decimal exacto (decimal.js vía Prisma), redondeo half-up; almacenamiento con 3 decimales, salida: kcal y sodio enteros, gramos 1 decimal. `null` se propaga; los totales suman lo conocido e informan `unknown[n]`.

## Datos de alimentos
- `SYNTHETIC_DEMO`: 37 alimentos con valores redondeados **para desarrollo**; marcados en API (`isSynthetic`) y UI. No son referencia.
- **USDA FoodData Central** (dominio público): importador implementado (`pnpm --filter api import:fdc <dir-csv>`), Foundation + SR Legacy, energía 1008→2047→2048, monto vacío = desconocido, upsert idempotente por `fdc:<id>`. Probado con fixtures; **no ejecutado con el dataset real** (descarga bloqueada por la red de este entorno). Nombres en inglés hasta traducir.
- **Open Food Facts** (ODbL, atribución obligatoria): fallback de código de barras detrás de `OFF_ENABLED`, cachea como `source: OFF` con el código como referencia; descarta productos sin energía por 100 g o valores imposibles; sal→sodio (÷2.5). Probado con HTTP stub; **no verificado en vivo** (host bloqueado).
- Pendiente: tabla argentina (ARGENFOODS u oficial), rendimiento crudo/cocido por receta.

## Derivación del coach (ADR-0013)
El coach no fija objetivos ni cantidades: usa los objetivos de este documento sólo como porcentajes. Ante señales de TCA, embarazo/lactancia, enfermedades o medicación, síntomas urgentes o crisis responde con una derivación fija a profesionales/recursos (`coach-safety.ts`, textos es/en) y no da consejos. Léxicos y textos requieren revisión profesional.
