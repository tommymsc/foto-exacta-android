# Foto Exacta — auditoría de app-debug.apk

Fecha: 2026-11-02. Archivo inspeccionado: APK entregada por el usuario.

## Resultados observables en el APK

- APK original: 157,227,727 bytes (aproximadamente 150 MiB), compilación **debug**, nunca distribuir directamente en Google Play.
- Identificador de paquete: `com.lauraapps.foto_exacta`; versión `0.2.0` (`versionCode` 2).
- Compilación Android API 36, aplicación marcada con `android:debuggable=true`.
- Permisos declarados por manifiesto fusionado: `INTERNET`, `READ_EXTERNAL_STORAGE`, `WRITE_EXTERNAL_STORAGE` limitada a API 28 y un permiso de receptor dinámico para el propio paquete.
- No se detectaron `READ_MEDIA_IMAGES`, `READ_MEDIA_VIDEO`, `CAMERA`, `ACCESS_FINE_LOCATION` ni `MANAGE_EXTERNAL_STORAGE` en la APK inspeccionada.
- Contiene bibliotecas nativas para arm64, armv7 y x86_64. Las bibliotecas `arm64-v8a` comprobadas tenían segmentos ELF alineados a 0x4000 o 0x10000 y datos ZIP alineados a 16,384 bytes. Es una señal técnica positiva, pero **no sustituye** la verificación de compatibilidad del bundle release en Play Console y dispositivos de 16 KB.
- No contiene aún el SDK de anuncios de AdMob, y no debe declararse que exhibe anuncios en la ficha hasta que se integre.

## Correcciones incluidas en el código V3

1. Nueva pantalla accesible de privacidad y ayuda, no solo un texto al fondo.
2. Límite a `READ_EXTERNAL_STORAGE` hasta API 32 en el manifiesto principal (confirmar permisos fusionados del AAB de release).
3. Ícono de aplicación propio para reemplazar el ícono predeterminado de Flutter.
4. Script de firma para AAB release con keystore y contraseñas fuera del repositorio.
5. Pipeline de pruebas y APK depuración/AAB firmado seleccionables desde GitHub Actions.
6. Versión aumentada a `0.3.0+3`; prueba adicional de accesibilidad a la sección de privacidad.

## Verificaciones pendientes (no afirmar aprobadas)

- La V3 necesita pasar `flutter analyze`, `flutter test` y `flutter build appbundle --release` en GitHub Actions.
- Verificar manifiesto y permisos **del nuevo AAB fusionado**, no solo APK debug V2.
- Instalar V3 en al menos 2 teléfonos de versiones Android distintas: cámara, selector, archivos HEIC/JPG/PNG/WEBP, guardado en Descargas, cierres inesperados, límites KB, orientación EXIF.
- Validación de 16 KB del **AAB de release** en Play Console.
- Declaraciones de privacidad y Seguridad de datos según el bundle final; revisar permisos y SDKs de terceros.
- Se necesita política pública alojada en HTTPS, correo de contacto real y capturas auténticas de la app.
- Faltan ID reales de AdMob, pruebas con unidades de anuncio de prueba, UMP, app-ads.txt y revisión de privacidad correspondiente si se desea lanzar con anuncios.
- Se necesita la clave de carga **privada** creada y protegida por el titular de la cuenta; nunca compartirla en chats ni subirla al repositorio.
