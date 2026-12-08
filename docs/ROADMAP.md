# Roadmap

Criterio de "terminado" para cada fase: funcionalidad implementada (sin placeholders declarados como completos), `scripts/quality.sh` verde, pruebas de la fase escritas y ejecutadas, STATUS actualizado con resultados reales.

| Fase | Contenido | Criterios de aceptación | Estado |
|---|---|---|---|
| 0 | Entorno, monorepo, docs fuente de verdad, ADRs, CI, script de calidad, esqueleto ejecutable | API arranca y responde `/v1/health`; app Flutter analiza y testea; CI definido | ✅ (CI definido, no ejecutado en GitHub: no hay remoto) |
| 1 | Registro → onboarding → búsqueda/manual → diario → persistencia/offline → dashboard | E2E backend del flujo; widget tests mobile; idempotencia offline; desconocido≠0 | ✅ backend + mobile (68 tests, prueba en vivo cliente↔API) |
| 2 | Hidratación, peso, progreso | Endpoints + UI + tests | ✅ backend + mobile (peso con gráfico; progreso 30/90 días sólo backend) |
| 3 | IA foto/texto con confirmación humana | Proveedor intercambiable, salida validada, sin nutrientes del modelo, límites de costo, tests de injection | ✅ backend con mock · ✅ UI de confirmación mobile (texto + foto) · ⏳ verificación live OpenAI/Gemini (requiere credenciales) |
| 4 | Código de barras con cámara + Open Food Facts, importador USDA FDC, voz (STT del SO) | Importadores con atribución y tests de parseo; datos reales trazables | 🟡 importador USDA FDC y fallback OFF implementados y testeados (fixtures/stub); escáner de barcode mobile (`mobile_scanner`) con alta de alimento propio para códigos desconocidos ✅; dictado por voz (STT del SO) en "Registrar con IA" ✅; falta ejecución con datos reales (red bloqueada) |
| 5 | Recetas editables, planes y listas de compras, hábitos sin culpa, recordatorios (FCM/APNs) | Cálculo de recetas con rendimiento crudo/cocido en backend | ✅ (salvo push) recetas editables ✅ (ADR-0008); lista de compras offline-first ✅ (ADR-0009); plan semanal ✅ (ADR-0010); hábitos sin culpa ✅ (ADR-0011); recordatorios locales ✅ (ADR-0012); push FCM/APNs bloqueado por credenciales del propietario |
| 6 | Coach IA con memoria consentida y guardrails (TCA, embarazo, casos médicos) | Evals de seguridad del coach; opt-in y borrado de memoria | ✅ con proveedor mock (ADR-0013); eval contra modelo real pendiente de credenciales |
| 7 | Suscripciones RevenueCat (sandbox), HealthKit/Health Connect opt-in, exportación de datos | Webhooks verificados; permisos mínimos | 🟡 exportación ✅ (ADR-0014); webhook RevenueCat autenticado, idempotente y ordenado + cupos premium ✅ con eventos sintéticos (ADR-0015), falta verificación con cuentas sandbox reales; importación de peso desde Salud con sólo permiso de lectura ✅ sin dispositivo (ADR-0016) |
| 8 | Hardening y salida | Pentest, revisión legal/nutricional, staging con proveedores reales, dispositivos físicos, accesibilidad auditada, políticas de stores | ⏳ requiere autorización y cuentas |

**No se declara listo para producción** hasta completar la fase 8.
