# Cómo probar Nutri AI en tu PC, Android y iPhone

Todo corre en **modo demo**: auth local, IA simulada (`isSimulated: true`) y 37 alimentos
**sintéticos** marcados. No hace falta ninguna cuenta externa. Compras (RevenueCat) y
Salud quedan deshabilitadas/opt-in salvo que las configures (ver al final).

Usuario demo (creado por el seed, sintético): `demo@nutri.local` / `demo-password-123`.
También podés registrarte desde la app.

---

## 1. PC: levantar el backend (obligatorio para todo lo demás)

Requisitos: Git, Node 24 (`.nvmrc`), pnpm 10.28 (`npm i -g pnpm@10.28.0`), Docker Desktop
(o un PostgreSQL 16 propio).

```bash
git clone https://github.com/<tu-usuario>/nutri-ai.git
cd nutri-ai
pnpm install
cp apps/api/.env.example apps/api/.env
```

Editá `apps/api/.env` y poné un `JWT_ACCESS_SECRET` aleatorio
(`openssl rand -base64 48`). Después:

```bash
docker compose up -d db
pnpm --filter api db:migrate
pnpm --filter api build
pnpm --filter api db:seed
pnpm --filter api dev          # compila y arranca leyendo apps/api/.env
```

Comprobá en el navegador:
- http://localhost:3000/v1/health → `{"status":"ok", "aiSimulated": true, ...}`
- http://localhost:3000/docs → Swagger para probar la API a mano.

La API escucha en `0.0.0.0:3000`, así que los teléfonos de tu misma Wi-Fi pueden llegar
a ella por la IP de tu PC.

### IP de tu PC en la red local
- Windows: `ipconfig` → "Dirección IPv4" del adaptador Wi-Fi (ej. `192.168.0.10`).
- macOS: `ipconfig getifaddr en0`.
- Linux: `hostname -I`.

Probá desde el navegador **del teléfono**: `http://192.168.0.10:3000/v1/health`.
Si no carga, es el firewall (permití Node en redes privadas o el puerto TCP 3000) o el
teléfono no está en la misma Wi-Fi (las redes de invitados suelen aislar dispositivos).

### Calidad completa (opcional)
```bash
scripts/quality.sh all   # lint, typecheck, unit, e2e (requiere DB nutri_test), Flutter analyze/test
```

---

## 2. Android

### Opción A — APK desde GitHub (sin instalar Flutter)
1. En GitHub: **Actions → Test builds → Run workflow**.
2. `api_base_url`: `http://<IP-de-tu-PC>:3000` (ej. `http://192.168.0.10:3000`).
3. Al terminar (~10 min), bajá el artifact `nutri-ai-debug-apk` (zip con `app-debug.apk`).
4. Pasalo al teléfono e instalalo (Android pide permitir "instalar apps de origen
   desconocido" para el navegador/gestor de archivos).

El APK es **debug**: firmado con clave de depuración, permite HTTP a tu PC y es algo más
lento que una release. La URL de la API queda fija en el APK; si cambia la IP de tu PC,
volvé a correr el workflow.

### Opción B — Flutter en tu PC
Requisitos: Flutter 3.50.2, Android Studio (SDK + emulador), JDK 17.

```bash
cd apps/mobile
flutter pub get
flutter run                                                   # emulador: usa http://10.0.2.2:3000
flutter run --dart-define=API_BASE_URL=http://192.168.0.10:3000   # teléfono por USB (depuración USB activada)
```

Para Salud (importar peso) en Android hace falta Health Connect (Android 14+ lo trae;
en 8–13 se instala desde Play Store).

---

## 3. iPhone

Apple **no permite instalar apps en un iPhone sin un Mac con Xcode** (o TestFlight, que
requiere la cuenta paga de Apple Developer, USD 99/año). GitHub Actions puede verificar que
compila (`ios_compile_check`), pero ese build no se puede instalar.

### Con un Mac (cuenta Apple gratuita)
1. Instalá Xcode y Flutter 3.50.2; `cd apps/mobile && flutter pub get`.
2. `open ios/Runner.xcworkspace` → target **Runner** → *Signing & Capabilities*:
   elegí tu Team (tu Apple ID personal) y cambiá el *Bundle Identifier* por uno único
   (ej. `com.<tu-nombre>.nutriai`).
   - Con cuenta gratuita, la capability **HealthKit** puede no estar disponible: si Xcode
     da error de firma, quitá HealthKit de *Signing & Capabilities* (la importación desde
     Salud no funcionará; el resto sí).
3. En el iPhone: *Ajustes → Privacidad y seguridad → Modo desarrollador* → activar (reinicia).
4. Conectá el iPhone por cable y:
   ```bash
   flutter run --dart-define=API_BASE_URL=http://192.168.0.10:3000
   ```
5. La primera vez: *Ajustes → General → VPN y gestión de dispositivos* → confiar en tu
   certificado de desarrollador.
6. Cuando la app pida **acceso a la red local**, aceptá (si lo negaste:
   *Ajustes → Nutri AI → Red local*).

Con cuenta gratuita la app instalada caduca a los 7 días: volvé a correr `flutter run`.

### Sin Mac
- TestFlight (cuenta paga) con un Mac en la nube o un servicio de CI con firma; o
- probá la API desde el iPhone con el navegador (`/docs`) mientras tanto.

---

## 4. Probar desde fuera de tu Wi-Fi (opcional)

Un túnel HTTPS (ej. `cloudflared tunnel --url http://localhost:3000`) te da una URL pública
temporal. Usala como `API_BASE_URL` / `api_base_url`. Exponer la API a Internet es tu
decisión: es un entorno demo, sin datos reales, y cerralo al terminar.

---

## 5. Qué probar (checklist)

| Área | Pasos |
|------|-------|
| Registro / login | Crear cuenta (mayor de 18, términos) o usar el usuario demo |
| Onboarding | Perfil → objetivos calculados por el backend |
| Diario | Buscar "arroz", agregar porción; un nutriente desconocido se ve `—`, no `0` |
| Offline | Modo avión → agregar comida → se encola; al volver se sincroniza |
| Hidratación / peso | Sumar agua, registrar peso, ver tendencia |
| Escáner | Código de barras de un alimento sintético (o búsqueda manual) |
| IA (simulada) | Foto o texto → estimación marcada como simulada → confirmar antes de registrar |
| Recetas / plan / compras | Crear receta, planificar, generar lista de compras |
| Coach | Mensaje al coach (respuestas simuladas, límites diarios) |
| Ajustes | Idioma es/en, tema, exportar mis datos (JSON), borrar cuenta |
| Plan | Pantalla de suscripción: sin claves muestra "compras no disponibles" (correcto) |
| Salud | Importar peso: requiere dispositivo real con Salud / Health Connect |

---

## 6. Problemas comunes

| Síntoma | Causa probable |
|---------|----------------|
| "No se pudo conectar" en el teléfono | IP equivocada, firewall de la PC, otra Wi-Fi, API apagada |
| Funciona en emulador, no en teléfono | El emulador usa `10.0.2.2`; el teléfono necesita la IP LAN (`--dart-define`) |
| iPhone no conecta a la IP LAN | Permiso de red local denegado (*Ajustes → Nutri AI → Red local*) |
| `JWT_ACCESS_SECRET` inválido al arrancar | Falta o tiene menos de 32 caracteres en `apps/api/.env` |
| Error de migración | PostgreSQL no está levantado (`docker compose ps`) |
| Compras deshabilitadas | Esperado sin claves RevenueCat (ADR-0015); no se simulan compras |

## 7. Compras en sandbox (avanzado, opcional)
Requiere cuentas propias de App Store Connect / Google Play Console y RevenueCat:
`--dart-define=REVENUECAT_APPLE_KEY=appl_…` / `REVENUECAT_GOOGLE_KEY=goog_…` en la app y
`REVENUECAT_WEBHOOK_AUTH` en `apps/api/.env`; el webhook necesita una URL pública (túnel).
Ver `docs/adr/0015-subscriptions-revenuecat.md`.
