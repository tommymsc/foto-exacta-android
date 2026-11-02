# Firma del AAB: secretos que no se comparten en el chat

Con Java JDK17 instalado en tu PC:

```powershell
& "$env:USERPROFILE\develop\jdk-17\bin\keytool.exe" -genkeypair -v -keystore "$env:USERPROFILE\foto-exacta-upload.jks" -alias upload -keyalg RSA -keysize 3072 -validity 10000
```

Crea contraseñas únicas, confirma la identidad solicitada y guarda copia del `.jks` y contraseñas fuera de la carpeta Git (disco cifrado / gestor seguro). El upload key no es la clave de firma de Play.

Genera el Base64 **solo en tu máquina**:

```powershell
[Convert]::ToBase64String([IO.File]::ReadAllBytes("$env:USERPROFILE\foto-exacta-upload.jks")) | Set-Content -NoNewline "$env:USERPROFILE\foto-exacta-upload-base64.txt"
```

En `https://github.com/tommymsc/foto-exacta-android/settings/secrets/actions` agrega:
`FE_UPLOAD_KEYSTORE_BASE64` (texto Base64 del archivo local), `FE_KEYSTORE_PASSWORD`, `FE_KEY_PASSWORD`, `FE_KEY_ALIAS` (`upload`), `FE_ADMOB_APP_ID`, `FE_ADMOB_BANNER_ID`, `FE_PRIVACY_URL`.

El workflow descarga secretos solo en el runner, configura Gradle para firma **release**, compila y comprueba firma JAR del AAB con `jarsigner -verify`. No envíes contraseña ni keystore a ChatGPT, ni lo subas al repositorio.

En Actions → **Foto Exacta - APK QA y AAB Play** → `aab_play_admob`, el artifact contendrá `app-release.aab` únicamente si todos los requisitos se completaron y la compilación pasó. Antes utiliza `apk_pruebas` para probar anuncios de prueba.
