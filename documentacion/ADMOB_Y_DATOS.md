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
