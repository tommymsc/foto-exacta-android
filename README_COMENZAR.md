# Foto Exacta V3 — Android / Google Play

Código fuente preparado tras auditar el APK V2 de depuración. **Aún no está publicado** ni existe un AAB firmado de esta V3 hasta ejecutar GitHub Actions con secretos de firma.

## Flujo desde GitHub Actions

- Actions → **Foto Exacta - Android QA y AAB** → `Run workflow`.
- `apk_prueba`: compila una APK debug para pruebas en un Android físico. Ejecuta análisis y tests.
- `aab_firmado`: construye release AAB, con los 4 secretos de firma configurados previamente. No publicar sin verificar permisos, política de privacidad pública, capturas auténticas y formulario Data Safety.

## Archivos importantes

- `app_source/lib/main.dart`: UI Flutter, compresión y pantalla de privacidad.
- `app_source/lib/core/compressor.dart`: motor de compresión JPEG local.
- `scripts/configurar_android.py`: API 36, manifest, marca y signing conditional.
- `branding/`: ícono y feature graphic diseñados para la app.
- `documentacion/AUDITORIA_APK.md`: resultados de la APK original.
- `documentacion/POLITICAS_Y_LANZAMIENTO.md`: requisitos para envío a Play.
- `documentacion/GUIA_DE_FIRMA_Y_PLAY.md`: crear y proteger claves de carga.
- `documentacion/ADMOB_DESPUES.md`: implementación de anuncios con consentimiento, pendiente.
- `privacidad/privacidad_foto_exacta_PLANTILLA.html`: borrador **no publicable** hasta introducir correo real, confirmar datos y alojar en sitio HTTPS.

El package ID es `com.lauraapps.foto_exacta` y la versión del proyecto `0.3.0+3`. No alterar el package ID una vez creada la ficha en Google Play.
