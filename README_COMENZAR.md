# Foto Exacta V4 — Repositorio Flutter para Google Play con AdMob

El repositorio contiene código Flutter (en `app_source/`), iconos y material promocional, test, un generador de Android y un workflow de GitHub Actions.

## Flujo de compilación
En Actions usa **Foto Exacta - APK QA y AAB Play**:
- `apk_pruebas`: APK DEBUG con anuncios **de prueba** y consentimiento UMP; valida en tu teléfono.
- `aab_play_admob`: exige secretos de AdMob, URL pública HTTPS y firma privada; genera `app-release.aab` para Google Play.

## Sitio web
El ZIP de entrega incluye una carpeta `sitio_plantilla/` y `PREPARAR_SITIO.py` (en el nivel superior del ZIP) para publicar política, soporte y `app-ads.txt` mediante Cloudflare Pages. No publiques sin reemplazar el correo de soporte.

## Antes de enviar a revisión
Lee `documentacion/PLAY_CONSOLE_INSTRUCCIONES.md`, `documentacion/ADMOB_Y_DATOS.md`, `documentacion/FIRMA_SEGURA.md`, `documentacion/ASO_FICHA_ES.md`. Google revisa la app en función de los binarios y las declaraciones reales. No hay AAB generado hasta que corra el workflow en verde.
