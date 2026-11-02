# Plan concreto de AdMob para Foto Exacta

**No incluir anuncios de producción sin IDs reales ni configurar consentimiento.** Esta V3 se compila sin SDK publicitario y sin anuncios para que la versión de base sea verificable.

## Diseño previsto

- Banner adaptable pequeño al final de la pantalla, separado de botones de selección y descarga; no cubrir acciones críticas.
- En una versión posterior se podría evaluar un intersticial con frecuencia limitada al terminar un flujo, nunca al abrir cámara, antes de descargar la imagen, cada toque ni de manera sorpresiva.
- El uso esencial (comprimir / guardar) debe seguir siendo gratuito.

## Integración técnica próxima

1. Crear la app de Foto Exacta en AdMob; copiar **App ID** y **banner ad unit ID** (son identificadores distintos).
2. Integrar el paquete oficial `google_mobile_ads` y añadir App ID a AndroidManifest.xml.
3. Solicitar información de consentimiento con UMP en cada lanzamiento y mostrar el formulario si se necesita. Comprobar `canRequestAds()` antes de cada primer anuncio.
4. En pruebas utilizar exclusivamente IDs de test proporcionados por Google; **no subir a producción** con IDs demo.
5. Actualizar política pública y sección "Seguridad de los datos" (Google Mobile Ads puede recopilar IP, interacciones, diagnósticos e identificadores de dispositivo). Marcar "Contiene anuncios" y revisar AD_ID.
6. Alojar app-ads.txt en la raíz del dominio del sitio de desarrollador realmente configurado en Google Play, y comprobar su rastreo en AdMob.
7. Compilar nueva versión firmada, probar en pista interna, verificar consentimiento, anuncios y ausencia de bloqueos.

## Fuentes
https://developers.google.com/admob/flutter/quick-start
https://developers.google.com/admob/flutter/privacy
https://developers.google.com/admob/flutter/banner
https://developers.google.com/admob/android/privacy/play-data-disclosure
https://support.google.com/admob/answer/9363762
