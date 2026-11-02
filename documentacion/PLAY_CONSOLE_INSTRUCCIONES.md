# Foto Exacta V4 — Checklist de Google Play

**No subas `app-debug.apk` a Google Play.** Publica únicamente un AAB release firmado tras terminar el flujo de QA.

## 1. Requisitos antes de enviar
- Aplicación Android: `com.lauraapps.foto_exacta` (el paquete es definitivo cuando se crea en Play Console).
- Versión prevista: 0.4.0 (4). Si ya se utilizó versionCode 4 en esta app, incrementarlo.
- API objetivo 36 (vigente desde 2026-08-31) y comprobar compatibilidad 16 KB en App Bundle Explorer.
- En la app, pruebas de cámara, galería, descargas, fotos grandes y rechazo de permisos. La versión nueva incorpora un SDK adicional, por lo que repite QA móvil con V4.
- Política de privacidad accesible globalmente mediante HTTPS, sin login, y desde la propia app. Ver `01_PRIVACIDAD_Y_SITIO.md`.
- Correo real de asistencia y sitio del desarrollador en Store Settings.
- Capturas de pantalla auténticas de Foto Exacta tomadas en un teléfono; como mínimo 2 para teléfono según ficha. El paquete incluye icono de alta resolución y gráfico destacado; NO reemplazar capturas por mockups inventados.
- Completar: Clasificación de contenido, Público objetivo, Contiene anuncios = SÍ para AAB con AdMob, Seguridad de los datos, Acceso a la app = no requiere cuenta, Declaraciones especiales si proceden.
- Publicación gratuita, categoría Herramientas/Fotografía según revisión de ficha; sin servicios gubernamentales ni promesas de aceptación de documentos.
- Firma: clave privada de **carga** (`upload key`) generada por el desarrollador y almacenada en secreto. Google Play administra la firma de distribución.

## 2. Probar en Play Console
1. Crear app nueva → Foto Exacta → idioma principal español → app → gratuita.
2. Configurar ficha y contacto → política publicada; subir `branding/play_icon_512.png`, `branding/feature_graphic_1024x500.png` y capturas **reales**.
3. Completar declaraciones según el AAB realmente elegido.
4. En pruebas internas, crear versión y cargar **app-release.aab** desde Artifacts de GitHub Actions.
5. Ejecutar revisión de pre-lanzamiento y revisar alertas, tamaño, dependencias y 16 KB; reparar antes de distribuir.
6. Si Play Console lo exige, realizar prueba cerrada con al menos 12 usuarios que acepten participar durante 14 días continuos antes de solicitar producción. No existe atajo seguro.

## 3. Datos y publicidad — borrador para revisar en Play
- Fotos y archivos: selección a petición del usuario; compresión local, no se envían a servidores propios.
- Tercero: Google Mobile Ads/UMP; información que puede recopilar: IP/ubicación aproximada, identificadores, interacciones, diagnóstico. Ver documento de Google SDK para finalizar **Data Safety**; no marcar automáticamente «No se recopilan datos».
- Publicidad: sí, para la AAB `aab_play_admob` con anuncios activos.
- Acceso: ninguno; no requiere cuenta ni credenciales.
- Público: herramienta general, no diseñada principalmente para niños. Seleccionar los grupos reales que corresponden, no asumir que es para niños.

## 4. Qué impide publicar inmediatamente
- App ID y Banner ID reales de **esta app** en AdMob.
- Política HTTPS desplegada y correo de soporte verificado.
- Upload keystore y cuatro secretos de GitHub para firmar.
- Nueva build V4 verde, prueba móvil con anuncios de prueba, capturas reales.
- Revisión de formularios Play Console y, si aplica, test cerrado.
