# Crear AAB de publicación firmado — sin publicar contraseñas

**Nunca uses `app-debug.apk` como versión de Play.** El AAB requiere la clave privada de carga del propietario de la app. Mantén copia de seguridad del archivo de firma y sus contraseñas fuera de repositorios y chats.

## 1. Generar una clave de CARGA privada en tu computadora

PowerShell en Windows con JDK 17 (ya instalado previamente):

```powershell
& "$env:USERPROFILE\develop\jdk-17\bin\keytool.exe" -genkeypair -v -keystore "$env:USERPROFILE\foto-exacta-upload.jks" -alias upload -keyalg RSA -keysize 3072 -validity 9125
```

Rellena nombre y contraseñas localmente, **no me envíes** esos datos. Guarda el .jks y contraseñas en almacenamiento privado y una copia de seguridad segura.

## 2. Convertir el keystore a Base64 (localmente)

```powershell
[Convert]::ToBase64String([IO.File]::ReadAllBytes("$env:USERPROFILE\foto-exacta-upload.jks")) | Set-Content -NoNewline "$env:USERPROFILE\foto-exacta-upload-base64.txt"
```

El archivo de texto Base64 es igualmente secreto: no subirlo a Git ni compartirlo.

## 3. Añadir secretos de GitHub

Repositorio privado → Settings → Secrets and variables → Actions → New repository secret:

- `FE_UPLOAD_KEYSTORE_BASE64`: contenido del texto Base64 local.
- `FE_KEYSTORE_PASSWORD`: contraseña del almacén.
- `FE_KEY_PASSWORD`: contraseña de la clave.
- `FE_KEY_ALIAS`: `upload`.

No pegues las contraseñas en este chat.

## 4. Compilar

GitHub → Actions → **Foto Exacta - Android QA y AAB** → **Run workflow** → `tipo = aab_firmado`.

Si falta un secreto, el workflow falla intencionalmente sin crear una AAB insegura. Al terminar en verde, descarga `FotoExacta-V3-AAB-firmado` desde Artifacts y comprueba su contenido antes de subirlo a la pista de pruebas internas.

**IMPORTANTE:** Esta configuración de firma debe validarse mediante la compilación exitosa en tu repositorio. No asumas que el AAB existe hasta que GitHub lo genere.
