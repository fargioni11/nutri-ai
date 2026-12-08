# Nutri AI — app móvil (Flutter)

Cliente iOS/Android de Nutri AI. Español (es-AR) primero, inglés segundo. El
cliente **no calcula** calorías, nutrientes ni objetivos: los muestra tal como
los devuelve la API (`docs/API.md`). Un nutriente `null` es **desconocido** y se
muestra como `—`, nunca como `0`.

## Requisitos

- Flutter 3.50.2 / Dart 3.14.2 (en el contenedor cloud: `export PATH=/opt/sdk/flutter/bin:$PATH`).
- Android SDK / Xcode para compilar o correr en dispositivo (no incluidos en el contenedor).
- Backend en `apps/api` corriendo (por defecto en el puerto 3000).

## Ejecutar

```bash
cd apps/mobile
flutter pub get
# Emulador Android (usa http://10.0.2.2:3000 por defecto)
flutter run
# Otro host / dispositivo físico / staging
flutter run --dart-define=API_BASE_URL=http://192.168.0.10:3000
```

| dart-define    | Default                                                              |
|----------------|----------------------------------------------------------------------|
| `API_BASE_URL` | `http://10.0.2.2:3000` en Android, `http://localhost:3000` en el resto |
| `REVENUECAT_APPLE_KEY` / `REVENUECAT_GOOGLE_KEY` | vacío ⇒ compras deshabilitadas (sin simulación). Claves **públicas** del SDK de RevenueCat (`appl_…` / `goog_…`); el secreto del webhook va sólo en el backend (ADR-0015) |

HTTP plano sólo está habilitado para desarrollo/pruebas: Android en los manifests de
`debug` y `profile` (`usesCleartextTraffic`), iOS con `NSAllowsLocalNetworking` y
`NSLocalNetworkUsageDescription` (permiso de red local para una API en la LAN).
Release requiere HTTPS. Guía para dispositivos reales: `docs/TESTING.md`; APK de
prueba desde GitHub Actions: workflow manual "Test builds".

## Estructura

```
lib/
  main.dart, app.dart          # bootstrap (Drift + settings) y MaterialApp.router
  core/
    config/                    # AppConfig (dart-define, versión de términos, TZ fallback)
    network/                   # Dio + AuthInterceptor (refresh con rotación) + AppFailure
    storage/                   # TokenStorage (flutter_secure_storage / memoria)
    db/                        # Drift: cache de DaySummary, OUTBOX, settings
    connectivity/              # online/offline (connectivity_plus, detrás de interfaz)
    settings/                  # idioma, tema, háptica (persistidos en Drift)
    router/                    # GoRouter + reglas de redirect (auth/onboarding)
    theme/                     # ColorScheme propio claro/oscuro + NutritionColors
    l10n/, utils/, widgets/, models/
  features/<feature>/{data,domain,presentation}
    auth, onboarding, diary (dashboard), foods, weight, settings
  l10n/                        # app_es.arb (plantilla), app_en.arb + generados
```

Repositorios detrás de interfaces (`domain/*_repository.dart`); las
implementaciones `Remote*Repository` usan `ApiClient`. Los tests los reemplazan
con fakes vía overrides de Riverpod.

### Offline

- `GET /v1/diary/days/{date}`: cada respuesta se guarda en `cached_days`. Sin
  red se muestra la copia (banner "Sin conexión") en modo sólo lectura.
- `POST /v1/diary/entries` y `POST /v1/hydration/entries` llevan `clientId`
  (UUID v4). Si falla por red se encolan en `outbox_entries` y se reenvían en
  orden FIFO al volver la conectividad o en el próximo refresh. El backend es
  idempotente por `clientId`. Un 4xx descarta el ítem; red/5xx corta el flush
  y conserva el orden.
- Logout / borrado de cuenta limpian tokens, cache y outbox.

## Codegen

```bash
dart run build_runner build --delete-conflicting-outputs   # Drift (lib/core/db/app_database.g.dart)
flutter gen-l10n                                           # ARB → lib/l10n/app_localizations*.dart
```

Los archivos generados están versionados. `flutter pub get` también regenera
l10n (`generate: true`). Textos: editar `lib/l10n/app_es.arb` (plantilla) y
`app_en.arb`.

## Calidad y tests

```bash
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze
flutter test                       # unit + widget (incluye el flujo completo con fakes)
flutter test integration_test      # requiere dispositivo/emulador
```

O desde la raíz: `scripts/quality.sh mobile`.

- Unit: modelos JSON (nulls = desconocido), interceptor de refresh (adapter HTTP
  fake, concurrencia, fallo de refresh), outbox con `NativeDatabase.memory()`,
  repositorio de diario offline/cache, fechas, redirects, controllers.
- Widget: validación de login/registro, opciones de ritmo según objetivo,
  dashboard con nutrientes desconocidos (`—` + aviso de datos incompletos),
  texto 1.5x sin overflow, detalle de alimento → repositorio con gramos/porción.
- `test/app_flow_test.dart` y `integration_test/app_flow_test.dart` comparten
  `test/helpers/app_flow.dart` (registro → onboarding → búsqueda → agregar →
  dashboard) con repositorios fake.

## Qué no se puede verificar en el contenedor

- No hay Android SDK ni Xcode: no se compiló APK/IPA ni se corrió en
  dispositivo. `integration_test/` sólo se analiza aquí (su flujo sí corre como
  widget test en `test/app_flow_test.dart`).
- Plugins nativos (`flutter_secure_storage`, `flutter_timezone`,
  `connectivity_plus`, sqlite de `drift_flutter`) no se ejercitaron en
  plataforma real; en tests están detrás de interfaces/fakes.
- Cambios de manifest/Info.plist (permisos, cleartext de debug) sin build real.
- No se probó contra el backend real; el contrato se tomó de `docs/API.md` y
  `packages/contracts/openapi.json`.
