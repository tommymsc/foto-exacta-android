# Foto Exacta — compilar APK en GitHub Actions (sin Gradle local)

## Por que esta ruta
La compilacion local falla por HTTPS / PKIX de Java y por descargas interrumpidas.
Este paquete permite construir en un servidor temporal de GitHub Actions. No usa
los scripts de reparacion previos ni modifica certificados de Windows/Java.

## Contenido
- `app_source/`: codigo Flutter V2 real, las seis pruebas y dependencias.
- `.github/workflows/crear-apk.yml`: flujo de compilacion **manual**.
- `scripts/configurar_android.py`: aplica API 36 a los archivos Android generados.
- `.gitignore`: excluye firmas y archivos temporales.

## Preparacion (una sola vez)
1. En https://github.com/ crea una cuenta si no tienes.
2. En https://github.com/new crea un repositorio **Private** llamado `foto-exacta-android`.
3. No marques README, .gitignore ni licencia: el paquete ya incluye archivos.
4. Extrae este ZIP, abre una terminal CMD o PowerShell en `FotoExacta_Compilacion_Nube`.
5. Ejecuta los comandos, reemplazando TU_USUARIO por tu nombre de usuario en GitHub:

```
git init -b main
git add .
git commit -m "Foto Exacta: fuente y compilacion Android en la nube"
git remote add origin https://github.com/TU_USUARIO/foto-exacta-android.git
git push -u origin main
```

Si Git pide configurar autor, define en ese repositorio (no necesitas hacerlo globalmente):

```
git config user.name "TU_NOMBRE"
git config user.email "TU_EMAIL_DE_GITHUB"
```

Y repite `git commit` y `git push`. Git puede abrir el navegador para que autorices el
acceso a GitHub; nunca pegues contrasenas ni tokens en esta conversacion.

## Compilar
1. Abre tu repositorio en GitHub.
2. Entra en **Actions** (habilita Actions si la pagina lo pide).
3. Elige **Foto Exacta - compilar APK de prueba**.
4. Pulsa **Run workflow** sobre rama `main`.
5. Al finalizar con icono verde, abre esa ejecucion.
6. En **Artifacts**, descarga `FotoExacta-APK-Prueba`.
7. Descomprime ese ZIP: contendra `app-debug.apk` para instalar en Android.

## Seguridad y limites
- Preferimos repositorio privado; no publiques el codigo ni fotos personales.
- El flujo solo se inicia manualmente, usa permisos de lectura, no contiene secretos,
  no firma una release y no publica en Google Play.
- El APK es **DEBUG** para pruebas, no apto para Play Console.
- El flujo usa acciones conocidas, incluyendo una accion externa para instalar Flutter.
  Revisa siempre el workflow antes de ejecutarlo.
- GitHub ofrece uso incluido en planes Free; revisa las cuotas de tu cuenta.
- Si falla en nube, los registros de Actions indican el paso exacto sin descargar
  Gradle repetidamente en la conexion local.
- No hemos compilado el APK en este entorno porque aqui no esta Flutter. La parte
  verificada localmente es la estructura del paquete; la compilacion se verificara en Actions.

## En tu equipo
No vuelvas a ejecutar `REPARAR_GRADLE...` ni `INSTALAR_GRADLE_RAPIDO...`.
No desactives validacion SSL, no importes certificados de procedencia desconocida.
Los certificados corporativos o de proxy deben gestionarse por un administrador autorizado.
