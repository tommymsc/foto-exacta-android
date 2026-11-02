# Lista de comprobación antes de lanzar Foto Exacta

## Google Play

- [ ] Crear la nueva aplicación en Play Console **sin cambiar el package ID** `com.lauraapps.foto_exacta`.
- [ ] Compilar **AAB release firmado**, no `app-debug.apk`.
- [ ] API objetivo 36, comprobarlo en App Bundle Explorer (vigente desde 2026-08-31).
- [ ] Comprobar 16 KB (Play Console y dispositivo/emulador apropiado); revalidar al añadir SDKs.
- [ ] Comprobar permisos combinados del AAB: selector del sistema; evitar READ_MEDIA_IMAGES / VIDEO y MANAGE_EXTERNAL_STORAGE salvo necesidad realmente justificada.
- [ ] Añadir ícono y capturas auténticas. La imagen destacada ya está incluida.
- [ ] Publicar en HTTPS política de privacidad (borrador en carpeta `privacidad`) y poner URL en Play Console; link o texto accesible en la app.
- [ ] Añadir correo real, web de desarrollador y soporte.
- [ ] Completar contenido de app: Seguridad de los datos, acceso a la app, clasificación de contenido, público objetivo y familias, anuncios, noticias/finanzas si aplica, etc. No responder automáticamente sin revisar la build final.
- [ ] Si la cuenta personal fue creada después de 2023-11-13 y aplica la política: realizar prueba cerrada con al menos 12 testers durante 14 días continuos y luego solicitar acceso a producción.
- [ ] Pruebas internas antes de pruebas cerradas. Confirmar que la versión guardada no pierde permisos ni falla al guardar imágenes.
- [ ] Publicar solo tras revisar el resumen de cambios y la ficha.

## AdMob — fase posterior, no incluir anuncios reales aún

- [ ] Crear aplicación nueva **Foto Exacta** dentro de AdMob, no usar el ID de una app anterior.
- [ ] Definir banner adaptable con espacio seguro lejos de botones críticos de exportación.
- [ ] Integrar `google_mobile_ads` (SDK oficial) y **UMP**. Llamar a `requestConsentInfoUpdate()` en cada inicio, mostrar formularios si son necesarios y comprobar `canRequestAds()` antes de cargar publicidad.
- [ ] Usar IDs de anuncios de PRUEBA durante QA; sustituir por IDs propios antes de la distribución pública. No forzar clics ni anuncios que impidan guardar.
- [ ] Crear o actualizar la política pública para mencionar proveedor publicitario, IP, actividad, diagnósticos e identificadores; modificar Data Safety y «Contiene anuncios».
- [ ] Añadir sitio web de desarrollador a Play y publicar `app-ads.txt` en la raíz del host del sitio declarado en Play; verificar que AdMob lo detecte.
- [ ] Si se usa identificador de publicidad, declarar lo correspondiente; verificar el permiso AD_ID fusionado y responder con exactitud en Play Console.
- [ ] No usar anuncios reales hasta finalizar UMP y revisar el flujo en países con requisitos de consentimiento.

## Fuentes oficiales de comprobación
- API 36: https://support.google.com/googleplay/android-developer/answer/11926878
- Tamaño de página 16 KB: https://developer.android.com/guide/practices/page-sizes
- Política de privacidad: https://support.google.com/googleplay/android-developer/answer/18265346
- Firmar AAB: https://developer.android.com/studio/publish/app-signing
- Pruebas en cuentas personales: https://support.google.com/googleplay/android-developer/answer/14151465
- AdMob Flutter: https://developers.google.com/admob/flutter/quick-start
- Consentimiento UMP: https://developers.google.com/admob/flutter/privacy
- Disclosure del SDK: https://developers.google.com/admob/android/privacy/play-data-disclosure
- App-ads.txt: https://support.google.com/admob/answer/9363762
