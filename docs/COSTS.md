# Modelo de costos (configurable, sin precios inventados)

Costo IA mensual estimado = `usuarios_activos × análisis_por_usuario_día × 30 × (tokens_in × precio_in + tokens_out × precio_out)`.

- `tokens_in/out` reales se registran por análisis en `AiAnalysis` (agregables por proveedor/modelo).
- Precios: completar desde la página oficial del proveedor al momento de contratar (cambian; no se fijan aquí).
- Coach: `usuarios_activos × mensajes_coach_por_usuario_día × 30 × costo_por_mensaje`; los tokens se registran en `AiAnalysis` con `inputKind: coach`. Tope por persona `COACH_DAILY_LIMIT_PER_USER` (20); la entrada está acotada (mensaje 500 + 6 turnos × 1200 caracteres + contexto agregado) y las derivaciones de seguridad no llaman al modelo.
- Plan Premium (ADR-0015): sube los cupos a `AI_DAILY_LIMIT_PER_USER_PREMIUM` y `COACH_DAILY_LIMIT_PER_USER_PREMIUM` (60/60 por defecto). Fijar el precio cuando se conozcan el costo por análisis/mensaje real y la comisión de la tienda (15–30%, según el programa) más la de RevenueCat; no se fijan precios acá.
- Palancas: `AI_DAILY_LIMIT_PER_USER`, `AI_MAX_OUTPUT_TOKENS`, imágenes en baja resolución, caché de resultados por hash de imagen (pendiente), plan pago con más análisis (fase 7).
