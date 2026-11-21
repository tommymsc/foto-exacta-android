# AdMob, UMP y app-ads.txt

## Crear Foto Exacta en AdMob
1. Abrir https://admob.google.com → Apps → Add app → Android → no publicada aún (si sigue sin estar listada).
2. Obtener **App ID** en formato `ca-app-pub-XXXXXXXXXXXXXXXX~NNNNNNNNNN` y crear unidad de **Banner** con formato `ca-app-pub-XXXXXXXXXXXXXXXX/NNNNNNNNNN`.
3. En Privacy & messaging configurar mensaje GDPR/EEA/UK y otros aplicables. El código consulta UMP al iniciar, presenta consentimiento cuando corresponde, comprueba `canRequestAds()` y muestra opción para cambiar preferencias cuando Google lo exija.
4. NO activar anuncios live en el APK de QA. El workflow `apk_pruebas` usa ID de prueba y banner de prueba públicos de Google.
5. Antes del AAB real, configurar en GitHub Actions Secrets: `FE_ADMOB_APP_ID`, `FE_ADMOB_BANNER_ID`, además de `FE_PRIVACY_URL` y los cuatro secretos de firma.
6. La compilación `aab_play_admob` BLOQUEA IDs de prueba o ausentes. No monetices hasta haber probado UMP y completado Data Safety.

## Data Safety
El SDK Google Mobile Ads puede recopilar y compartir dirección IP (ubicación aproximada), interacciones, diagnóstico, identificadores de dispositivo y publicidad. Revisa la matriz oficial https://developers.google.com/admob/android/privacy/play-data-disclosure y responde en Play Console según la configuración final; no podemos declarar que no se recopilan datos.

## app-ads.txt
Publica el sitio web desde `01_PRIVACIDAD_Y_SITIO.md`. En su raíz debe estar `app-ads.txt` generado a partir de TU ID de editor `pub-...`. Indica exactamente ese sitio web en la ficha de desarrollador de Play Console. Tras aparecer en Play, solicita rastreo en AdMob, que puede tardar en detectarlo. No confundas App ID de AdMob (`ca-app-pub-...~...`), unidad de anuncios (`.../...`) y Publisher ID (`pub-...`).


## Intersticial Foto Exacta (actualización código 18)

- Unidad de AdMob en publicación: `ca-app-pub-2506564165861733/5006025371`. No usarla para probar en dispositivos de desarrollo.
- En QA se utiliza el intersticial de prueba oficial: `ca-app-pub-3940256099942544/1033173712`.
- UMP debe permitir solicitudes; el anuncio se precarga, sin interrumpir compresión ni guardar la imagen.
- La app confirma que el archivo se guardó y solo al pulsar «Continuar» en la confirmación puede presentar un anuncio precargado. La sesión debe superar 40 segundos y debe existir una pausa de dos minutos entre anuncios mostrados.
- Si no hay anuncio listo o no existe consentimiento, el usuario continúa inmediatamente, sin bloqueo.
- El controlador registra eventos load, show, impression y failure sin enviar fotos ni datos personales al log.
- No se garantizan impresiones para todas las sesiones; la política de AdMob rechaza los intersticiales inesperados al inicio y al salir.

## R8: seguimiento de incompatibilidad

El script `scripts/configurar_android.py` contiene una mitigación de un error previo al inicio de release relacionado con WorkManager/Room. El nuevo parámetro `FE_FORCE_R8=true` permite compilar exclusivamente una variante QA optimizada para evaluar el error; **no se habilita R8 en el AAB de publicación** sin verificar primero el arranque en dispositivo, reanudación de tareas y ausencia de fallos. No hay requisito de política Google Play que obligue universalmente a activar R8.

## Preparación para Google Play

- Revisar el versionCode más alto ya cargado en Play antes de subir el nuevo código 18.
- Validar `applicationId` `com.lauraapps.foto_exacta`, minSdk24 y targetSdk36.
- Confirmar clave de subida original (mismo certificado que el paquete anterior); no crear otro almacén de claves para reemplazar una app ya cargada.
- Configurar App ID AdMob, banner, política HTTPS y firma de producción por los secretos FE_* previamente existentes. El intersticial se incorpora en la compilación en modo live.
- Antes de enviar, comprobar en Play Console los cambios de compatibilidad de dispositivos y el estado de Data Safety / política de privacidad.
