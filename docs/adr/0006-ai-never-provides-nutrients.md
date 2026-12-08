# ADR-0006: La IA nunca aporta valores nutricionales
- Estado: aceptado · 2026-12-07
- Decisión: el esquema de salida del modelo sólo admite label, preparación, confianza y rango de gramos. Los nutrientes se obtienen de alimentos trazables tras confirmación humana. Proveedores (mock/OpenAI/Gemini) intercambiables por env; mock marcado `isSimulated`.
- Consecuencias: precisión de calorías acotada por la base y la corrección del usuario, no por el modelo; reduce superficie de alucinación y de prompt injection.
