# Producto — Nutri AI (nombre provisional)

> Reconstruido desde `PROMPT-MAESTRO.md` (ver ADR-0001): el kit original no incluía este archivo.

## Propuesta
App móvil (iOS/Android) de nutrición y bienestar general para **adultos 18+**, es-AR primero y en, unidades métricas. Registro rápido (foto, texto, voz, código de barras, búsqueda, manual) con **datos nutricionales trazables** y cálculo determinista en backend. La IA propone; la persona confirma.

## Principios no negociables
1. Bienestar general, no medicina: sin diagnósticos, prescripciones ni promesas.
2. Desconocido ≠ cero. Cada valor muestra su fuente; los datos de demo se marcan como tales.
3. Hábitos sin culpa: sin colores de "error" por exceder objetivos, sin lenguaje moralizante sobre alimentos.
4. Objetivos seguros: déficit/superávit acotados, piso energético, IMC bajo ⇒ no se permite objetivo de pérdida; casos sensibles ⇒ sugerir profesional.
5. Privacidad: datos de salud nunca para publicidad; borrado de cuenta real; IA con memoria sólo con consentimiento.

## Alcance funcional y estado
| Área | Estado |
|---|---|
| Registro/login, refresh rotativo, borrado de cuenta | Implementado (local); Supabase detrás de config, no verificado contra proyecto real |
| Onboarding y objetivos (Mifflin-St Jeor v1) | Implementado; **requiere revisión de nutricionista** |
| Búsqueda de alimentos, detalle, porciones, alimentos propios | Implementado (backend + mobile) |
| Código de barras | Backend (catálogo + fallback OFF detrás de flag, equivalencia UPC-A/EAN-13/GTIN-14); escáner de cámara mobile con ingreso manual y alta de alimento propio si no existe (sin probar en dispositivo real) |
| Diario por comidas, edición/borrado, totales con desconocidos | Implementado |
| Hidratación, peso, progreso 7/30/90 días | Backend completo; mobile: agua y peso con gráfico (progreso multi-período pendiente en UI) |
| Análisis de comida por foto/texto con IA | Backend implementado con proveedor **simulado**; OpenAI/Gemini detrás de config, no verificados en vivo; UI mobile "Registrar con IA" (texto y foto) con confirmación ítem por ítem y banner "Resultado simulado" |
| Offline (caché + outbox idempotente) | Implementado en mobile (ver STATUS) |
| Voz | Dictado con el reconocimiento de voz del sistema en "Registrar con IA": el texto se revisa antes de analizar; sin audio en el backend; sin probar en dispositivo real |
| Recetas editables | Crear/editar/borrar con ingredientes de la base, porciones y peso cocido opcional; cálculo por porción y por 100 g en backend; desconocidos propagados; registro de porciones en el diario (ADR-0008) |
| Lista de compras offline-first (manual + desde recetas) | Hecho (fase 5, ADR-0009) |
| Plan semanal (planificar, registrar en el diario, generar lista de compras) | Hecho (fase 5, ADR-0010) |
| Hábitos sin culpa (metas semanales flexibles, sin rachas ni colores de error) | Hecho (fase 5, ADR-0011) |
| Recordatorios locales (opt-in, sin datos de salud en el aviso, no recuerdan lo ya hecho) | Hecho (fase 5, ADR-0012); push remoto bloqueado por credenciales |
| Coach IA (consejos generales, derivación fija ante TCA/embarazo/casos médicos/crisis, memoria opt-in de preferencias, conversación no guardada) | Hecho con proveedor **simulado** (fase 6, ADR-0013) |
| Exportación de datos (JSON completo, desde Ajustes) | Hecho (fase 7, ADR-0014) |
| Suscripción Premium (más análisis IA y mensajes del coach por día; el registro siempre gratis) | Implementado con RevenueCat; sin cuentas reales: compras deshabilitadas hasta configurar claves y webhook (ADR-0015) |
| Importar peso desde Apple Salud / Health Connect (sólo lectura, con confirmación) | Implementado, sin probar en dispositivo (ADR-0016) |
| Push remoto | Pendiente (credenciales FCM/APNs) |

## Fuera de alcance explícito
Menores de 18, embarazo/lactancia como objetivo de pérdida, recomendaciones clínicas, venta de datos.
