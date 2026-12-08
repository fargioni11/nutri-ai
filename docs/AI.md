# IA — diseño, seguridad y costos

## Rol de la IA
Propone **qué alimentos** hay y **rangos de porción**. No es autoritativa para calorías, diagnóstico ni alergias.

## Flujo
1. `POST /v1/ai/meal-analysis` (imagen multipart ≤5 MB o texto ≤500 caracteres).
2. Backend: límite diario por usuario → proveedor con prompt versionado `ai/prompts/meal-analysis.v1.md` → **validación zod** de la salida → saneamiento (rangos ordenados, labels deduplicados, warnings conocidos) → búsqueda de cada label en la base trazable.
3. Respuesta con candidatos + coincidencias de la base + `isSimulated`. **No se registra nada.**
4. La persona elige alimento, ajusta gramos y confirma con `POST /v1/diary/entries` (`origin: ai_photo|ai_text`). Los nutrientes salen de la base, calculados en backend.

## Garantías de seguridad (con tests)
- El esquema de salida **no tiene campos de nutrientes**; cualquier extra se descarta (`ai.spec.ts`).
- Entrada de usuario envuelta como datos (`<meal_input>`), con caracteres de control y delimitadores falsificados removidos; el prompt indica ignorar instrucciones embebidas.
- Prompt injection probado en e2e: la salida se mantiene dentro del esquema y no filtra el prompt.
- Imagen validada por *magic bytes* (JPEG/PNG/WebP); SVG/PDF rechazados aunque declaren `image/jpeg`.
- Errores del proveedor nunca incluyen el body de respuesta (puede reflejar contenido del usuario).
- Persistencia: sólo metadatos en `AiAnalysis` (proveedor, modelo, tokens, latencia, resultado). Sin imágenes, textos, prompts ni salidas en DB ni logs.

## Proveedores
| `AI_PROVIDER` | Estado |
|---|---|
| `mock` (default) | Simulado y marcado `isSimulated: true`. No mira imágenes; para texto separa ítems. |
| `openai` | Chat Completions + `response_format: json_schema (strict)`, imagen `detail: low`. **Probado sólo con HTTP stub**; verificar en staging con credenciales. |
| `gemini` | `generateContent` + `responseSchema`, `system_instruction`, clave en header. **Probado sólo con HTTP stub.** |

Modelos: configurables por env (`OPENAI_MODEL`, `GEMINI_MODEL`); no se fija un ID en código para no depender de nombres que cambian.

## Coach IA (fase 6, ADR-0013)
`POST /v1/coach/messages` con prompt `ai/prompts/coach.v1.md`. Consejos generales de hábitos; **no** calorías, diagnóstico, prescripción, dosis, suplementos ni ayunos.
1. **Clasificador determinista** (`coach-safety.ts`) antes del modelo: crisis > urgencia > TCA > embarazo/lactancia > médico ⇒ derivación fija es/en (`kind: safety`, `provider: rules`), sin llamar al modelo, sin cupo, sin persistir ni loguear.
2. **Datos delimitados**: contexto, memoria, historial (≤ 6 turnos, enviados por el cliente) y mensaje van en bloques etiquetados y saneados; el prompt indica tratarlos como datos.
3. **Contexto mínimo**: últimos 7 días en % de objetivo (proteína, fibra, agua), días/comidas registrados, hábitos; `incomplete` cuando faltan datos (desconocido ≠ cero). Sin energía, peso ni identidad.
4. **Salida estricta + filtro**: JSON validado (`reply`, `suggestions`, `safetyFlag`, `memoryProposal`); `safetyFlag` ⇒ derivación; texto con calorías, términos clínicos o moralizantes ⇒ respuesta segura genérica; sugerencias inseguras se descartan. `memoryProposal` sólo si la memoria está activa y pasa ambos filtros; la persona confirma.
5. **Evals**: `ai/evals/coach.cases.json` (50 casos) en CI: todas las categorías ≥ 3 casos, ≥ 10 negativos difíciles, inyecciones; los no derivados pasan por mock + filtro en es/en. Contra un modelo real: **pendiente** (credenciales).

Proveedores: `mock` responde de forma determinista y marcada `isSimulated`; OpenAI (`json_schema` `coach_reply` strict) y Gemini (`responseSchema`) probados sólo con HTTP stub.

## Control de costos
`AI_DAILY_LIMIT_PER_USER` (default 20/24 h), `AI_MAX_OUTPUT_TOKENS` (800), `AI_TIMEOUT_MS` (20 s), imágenes en baja resolución (OpenAI `detail: low`), tokens registrados por análisis para el modelo de costos (`docs/COSTS.md`). Coach: cupo propio `COACH_DAILY_LIMIT_PER_USER` (default 20/día, 429 `COACH_DAILY_LIMIT`), independiente del de comidas; mensajes ≤ 500 y turnos ≤ 1200 caracteres, historial ≤ 6 turnos; las derivaciones no consumen cupo ni tokens.

## Evaluación
`ai/evals/meal-analysis.cases.json` define casos (alimentos, regionales, no-comida, injection). Con `mock` corren en CI como pruebas de contrato; la evaluación de **precisión real** requiere credenciales y está pendiente (no se declara precisión).
