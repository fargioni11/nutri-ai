# ADR-0014 — Exportación de datos personales

**Estado:** aceptada · **Fecha:** 2026-12-07

## Contexto
La fase 7 pide exportación de datos. La Ley 25.326 (AR) da derecho de acceso y el GDPR, si aplica, también portabilidad en un formato estructurado y legible por máquina. Los datos incluyen datos de salud (peso, comidas, objetivos), así que el archivo es sensible.

## Decisión
- `GET /v1/me/export` devuelve **un JSON** (`formatVersion: 1`) como descarga (`Content-Disposition: attachment; filename="nutri-ai-export-AAAA-MM-DD.json"`, `Cache-Control: no-store`). Se arma en el momento; no se guarda ninguna copia en el servidor.
- Contenido: cuenta (email, nombre, idioma, proveedor, términos aceptados, confirmación 18+), perfil, objetivos, diario (con alimento por nombre/fuente y snapshot nutricional), agua, peso (con `source`), alimentos propios con porciones, recetas con ingredientes, lista de compras, plan semanal, hábitos y check-ins, coach (consentimiento y notas de memoria) y uso de IA (sólo metadatos, lo único que existe).
- Exclusiones: hash de contraseña, refresh tokens, columnas internas de búsqueda e ids técnicos irrelevantes. Los alimentos del catálogo aparecen sólo dentro de las entradas que los usan.
- Números como JSON numbers. Los nutrientes desconocidos quedan como `null` (desconocido ≠ cero).
- Límite propio de **3 exportaciones por minuto** (consulta pesada).
- Mobile: Ajustes › "Exportar mis datos". Un diálogo avisa que el archivo incluye datos de salud y nada se descarga antes de confirmar. El archivo pasa a la hoja de compartir del SO: la persona elige dónde guardarlo o a quién enviarlo. El archivo temporal vive en una carpeta propia de la caché y se borra al empezar la siguiente exportación (no en cuanto se cierra la hoja: la app receptora puede seguir leyéndolo); el SO también limpia la caché.
- Sin CSV en v1: un único JSON versionado es más simple de mantener y completo. Se puede sumar CSV por sección si se pide.

## Consecuencias
- Si cambia la forma del archivo, hay que subir `formatVersion` y documentarlo en `docs/API.md`.
- Cuentas con años de datos generan un JSON grande en memoria. Si llega a ser un problema, se pasa a streaming o a un job asíncrono.
- La exportación no incluye conversaciones del coach, fotos ni textos enviados a la IA, porque nunca se guardan.
