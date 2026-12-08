# Nutri AI — kit de arranque para Claude Code

Este repositorio contiene instrucciones, especificaciones y configuración inicial; NO es todavía la aplicación. Nombre provisional, sin credenciales ni cuentas creadas.

## Inicio
1. Descomprimí el ZIP en una carpeta nueva. Abrí una terminal en `nutri-ai-claude-kit` (donde está CLAUDE.md). Instalá Claude Code, Flutter estable, Git, Node LTS, pnpm, Docker y Android SDK según sus guías si faltan; iOS requiere macOS/Xcode o CI macOS. No ejecutes comandos de instalación desconocidos sin revisarlos.
2. Opcional recomendado: plugin oficial de Dart/Flutter (incluye MCP Dart; no duplicarlo en .mcp.json):
   ```bash
   claude plugin marketplace add flutter/agent-plugins
   claude plugin install dart-flutter@dart-flutter
   claude plugin marketplace list
   ```
   Revisá el repositorio oficial de reglas Flutter enlazado en https://docs.flutter.dev/ai/get-started y agregá las reglas pertinentes a CLAUDE.md respetando restricciones existentes. Si no instalás plugin, alternativa: `claude mcp add --scope project dart -- dart mcp-server` (comprobar `dart mcp-server --help` antes).
3. `.mcp.json` ya declara Context7 remoto. Revisá y aprobá el servidor sólo si confiás en él; si requiere autenticación, configurala según docs oficiales (no guardes tokens en git). No envíes información personal o código privado a servicios de docs. Verificá con `claude mcp list` y `/mcp`; deshabilitá si no está disponible. Los MCP no son obligatorios para compilar.
4. Iniciá `claude` en la raíz. Podés pegar el contenido de PROMPT-MAESTRO.md o simplemente enviar: `Leé PROMPT-MAESTRO.md completo y ejecutalo. Empezá por fase 0. Implementá el producto, no sólo el plan. Actualizá docs/STATUS.md y avanzá por fases verificadas.`
5. En sesiones posteriores: `/continue-project` o `Leé docs/STATUS.md y continuá la próxima tarea pendiente.` Skills adicionales: `/build-phase`, `/quality-gate`, `/ai-eval`, `/release-check`. Revisá `/agents` y `/doctor` si hay problemas.

## Modelos
El modelo de Claude Code depende de tu cuenta: elegí el modelo de mayor capacidad disponible para arquitectura y revisión; usá modelos más económicos si lo preferís para tareas simples. Los subagentes heredan el modelo principal para no depender de IDs obsoletos. La IA de la app usa proveedores distintos y requiere claves y facturación independientes. Empezar con AI_PROVIDER=mock, sin datos personales. No usar `--dangerously-skip-permissions`.

## Opcionales posteriores
Figma MCP para diseño si hay acceso; GitHub MCP si se necesita trabajar con issues/PR (permisos mínimos); MCP de base de datos sólo sobre entorno local de prueba con cuenta read-only; no conectar producción. Instalar por documentación oficial y no habilitar servidores innecesarios. No hay hooks automáticos ejecutando comandos externos en este kit; Claude deberá generar scripts locales de calidad y CI verificables antes de considerar hooks, para evitar fallos en un repo aún vacío. No activar autoaprobaciones globales.

## Qué queda por hacer
Claude Code debe crear el código, dependencias, tests, migraciones, CI y documentación de despliegue. Requiere cuentas/credenciales para integraciones reales, dispositivos y revisión legal/nutricional antes de lanzamiento. Las reglas de permisos no sustituyen aislamiento del sistema operativo. El kit no ejecutó Claude Code ni validó conexiones MCP; verificar localmente. No incluye material protegido de Foodvisor.
