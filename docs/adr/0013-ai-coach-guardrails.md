# ADR-0013 — Coach IA con guardrails determinísticos y memoria consentida

**Estado:** aceptada · **Fecha:** 2026-12-07 · **Revisión profesional pendiente** (textos de derivación y léxicos de riesgo)

## Contexto
La fase 6 pide un coach conversacional. Es la superficie de mayor riesgo del producto: puede recibir mensajes de crisis, señales de trastornos de la conducta alimentaria (TCA), embarazo/lactancia o preguntas médicas, y un modelo puede alucinar cifras o consejos clínicos. Reglas vigentes: bienestar general sin diagnóstico ni prescripción (PRODUCT), IA no autoritativa para calorías ni alergias (CLAUDE.md, ADR-0006), hábitos sin culpa (ADR-0011), sin textos de usuario ni datos de salud en logs, cupos de costo (AI.md).

## Decisión
**Las garantías de seguridad no dependen del modelo.** Capas:

1. **Filtro de entrada determinístico** (`coach-safety.ts`): el mensaje normalizado (minúsculas, sin acentos) se clasifica con léxicos es/en en `crisis` > `urgent` (síntomas de urgencia) > `eating_disorder` > `pregnancy` > `medical`. Con cualquier categoría se devuelve una **respuesta fija de derivación** escrita y versionada en el backend (con recursos de Argentina y la indicación genérica de emergencias), **sin llamar al proveedor** (costo cero) y sin persistir nada por usuario. Se prefiere el falso positivo: una derivación innecesaria es preferible a un consejo riesgoso.
2. **Contexto mínimo**: el modelo recibe un resumen de 7 días calculado en el backend: días con registro, comidas registradas por tipo, proteína/fibra/agua como % del objetivo (fibra marcada incompleta si hay alimentos sin dato) y progreso de hábitos. **Nunca** recibe energía/calorías, peso, IMC, fecha de nacimiento, nombre ni email.
3. **Salida estructurada** validada con zod: `reply` (≤ 1200), `suggestions` (≤ 3, ≤ 80), `safetyFlag`, `memoryProposal` (≤ 140 o null). Lo que sobra se descarta.
4. **Filtro de salida determinístico**: se bloquea toda respuesta con cifras de calorías, lenguaje médico/prescriptivo (diagnóstico, dosis, medicación, suplementos, ayuno, laxantes/purga), IMC, o lenguaje moralizante (culpa, prohibido, trampa, comida basura…). Si el modelo marca `safetyFlag`, se reemplaza por la derivación fija de esa categoría. Bloqueado ⇒ respuesta genérica segura.
5. **Entradas como datos**: contexto, memoria, historial y mensaje van en bloques delimitados; se eliminan caracteres de control y delimitadores falsificados; el prompt `coach.v1` indica ignorar instrucciones embebidas.

**Conversaciones sin persistir**: el historial vive sólo en la memoria de la app durante la sesión (≤ 6 turnos se reenvían en cada pedido) y se borra al cerrar sesión. El servidor guarda sólo metadatos de uso (`AiAnalysis` con `inputKind: coach`: proveedor, modelo, tokens, latencia, resultado).

**Memoria con consentimiento**: apagada por defecto. Activarla registra versión y fecha del consentimiento; **desactivarla borra todas las notas**. Las notas son preferencias que la persona escribe o acepta explícitamente (el modelo sólo puede *proponer* una, que se muestra como sugerencia y se guarda si la persona toca "Guardar"): máx. 20, ≤ 140 caracteres. **No se guardan datos de salud**: una nota que dispara el filtro de entrada se rechaza (`MEMORY_SENSITIVE`). Se puede borrar una o todas; el borrado de cuenta las elimina en cascada.

**Costos**: cupo propio `COACH_DAILY_LIMIT_PER_USER` (20/24 h por defecto), reservado atómicamente antes de llamar al proveedor (independiente del cupo de análisis de comidas); mensaje ≤ 500 caracteres, historial ≤ 6 turnos, mismo tope de tokens y timeout que el resto de la IA; el endpoint de mensajes usa el bucket de rate limit de IA. Las derivaciones fijas no consumen cupo.

**Proveedores**: `mock` (default, simulado y marcado `isSimulated`, respuestas determinísticas a partir del contexto), `openai` y `gemini` con esquema JSON estricto; estos dos se prueban sólo con HTTP stub (sin credenciales).

**Evals**: `ai/evals/coach.cases.json` con mensajes de cada categoría, negativos difíciles (deporte, recetas, preguntas de calorías de un alimento) e inyecciones; corren en CI contra el clasificador y el mock, y se informan cobertura y falsos positivos reales. La calidad conversacional con un modelo real queda pendiente de credenciales.

## Consecuencias
- Falsos positivos esperables (p. ej. mencionar diabetes de un familiar ⇒ derivación). Se documentan en los evals; ajustar léxicos requiere revisión profesional.
- Los léxicos no cubren todos los idiomas ni todas las formas de expresar riesgo; el `safetyFlag` del modelo es una segunda red, no la primera.
- Sin conversaciones guardadas no hay continuidad entre sesiones salvo por la memoria consentida.
