# Inventario de dependencias (backend)

| Paquete | Versión | Uso | Licencia |
|---|---|---|---|
| @nestjs/{common,core,platform-express,testing} | ^12.6.3 | framework HTTP / DI | MIT |
| @nestjs/swagger | ^12.1.3 | OpenAPI | MIT |
| @nestjs/throttler | ^6.8.0 | rate limiting | MIT |
| prisma, @prisma/client, @prisma/adapter-pg | 7.10.1 | ORM / migraciones | Apache-2.0 |
| pg | ^8.23 | driver PostgreSQL | MIT |
| zod | ^4.6.7 | validación + JSON Schema | MIT |
| jose | ^6.3.0 | JWT/JWKS | MIT |
| argon2 | ^0.45.2 | hash de contraseñas | MIT |
| helmet | ^8.3.0 | headers de seguridad | MIT |
| jest / ts-jest / supertest | 30 / 29.4 / 7.3 | tests | MIT |
| typescript | 6.0.3 | compilador | Apache-2.0 |
| eslint / typescript-eslint / prettier | 9 / 8.74 / 3.10 | calidad | MIT |

Mobile: ver `apps/mobile/pubspec.yaml` / `pubspec.lock` y `apps/mobile/README.md`. Agregados en fase 5: `flutter_local_notifications` ^23.0.4 (BSD-3-Clause; recordatorios locales, requiere desugaring en Android) y `timezone` ^0.11.2 (BSD-2-Clause). Agregados en fase 7: `share_plus` ^13.3.1 (BSD-3-Clause; hoja de compartir para la exportación), `path_provider` ^2.1.6 (BSD-3-Clause; archivo temporal), `purchases_flutter` ^12.1.0 (MIT; RevenueCat; requiere SPM en iOS y API 24+ en Android) y `health` ^14.0.0 (MIT; Apple Salud / Health Connect; requiere iOS 15, Android API 26, compileSdk 37 y `FlutterFragmentActivity`).
Datos: USDA FDC (dominio público/CC0) y Open Food Facts (ODbL, requiere atribución y share-alike de la base) — aún no integrados.
