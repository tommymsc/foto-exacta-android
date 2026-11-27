#!/usr/bin/env python3
"""Configura los parametros Android sin depender de modificaciones manuales."""
from pathlib import Path
import re
import sys
import shutil

if len(sys.argv) != 2:
    raise SystemExit('Uso: python3 scripts/configurar_android.py foto_exacta')
root = Path(sys.argv[1])
build = root / 'android/app/build.gradle.kts'
manifest = root / 'android/app/src/main/AndroidManifest.xml'
if not build.is_file() or not manifest.is_file():
    raise SystemExit('No se generaron los archivos de Android esperados.')
content = build.read_text(encoding='utf-8')
for prop, val in [('compileSdk', '36'), ('targetSdk', '36'), ('minSdk', '24')]:
    content, count = re.subn(r'(?m)^(\s*)' + prop + r'\s*=\s*[^\r\n]+',
        lambda m: m.group(1) + prop + ' = ' + val, content)
    if count != 1:
        raise SystemExit(f'Se esperaba un {prop} en {build}: encontrados {count}')
# La firma release requiere KEYSTORE_FILE. Sin ella jamás se reutiliza
# la clave de depuración como si fuera clave de publicación.
if 'signingConfigs {' not in content:
    marker = '    buildTypes {'
    block = '''    signingConfigs {
        if (!System.getenv("KEYSTORE_FILE").isNullOrBlank()) {
            create("release") {
                storeFile = file(System.getenv("KEYSTORE_FILE"))
                storePassword = System.getenv("KEYSTORE_PASSWORD")
                keyAlias = System.getenv("KEY_ALIAS")
                keyPassword = System.getenv("KEY_PASSWORD")
            }
        }
    }
'''
    if marker not in content:
        raise SystemExit('No se encontró buildTypes; no se modificó firma')
    content = content.replace(marker, block + marker, 1)
content, signing_count = re.subn(
    r'signingConfig\s*=\s*signingConfigs\.getByName\("debug"\)',
    'signingConfig = if (!System.getenv("KEYSTORE_FILE").isNullOrBlank()) signingConfigs.getByName("release") else null',
    content, count=1)
if signing_count != 1:
    raise SystemExit('Firma debug inesperada en plantilla Flutter; revisar antes de publicar')
# No se usan IDs reales hasta que GitHub los aporte desde Secrets.
# El placeholder se agrega al defaultConfig ya existente.
if 'manifestPlaceholders["admobAppId"]' not in content:
    content = re.sub(
        r'(defaultConfig\s*\{)',
        r'\1\n        manifestPlaceholders["admobAppId"] = System.getenv("ADMOB_APP_ID") ?: "ca-app-pub-3940256099942544~3347511713"',
        content, count=1)
# Optimización R8 con protección de componentes reflectivos de arranque.
# Flutter genera Android en CI, por eso se modifica el Gradle generado aqui.
release_match = re.search(r'(?m)^\s*(?:getByName\("release"\)|release)\s*\{', content)
if release_match is None:
    raise SystemExit('No se encontro buildTypes.release en plantilla Flutter')
release_start = release_match.end()
release_end = content.find('\n        }', release_start)
if release_end == -1:
    raise SystemExit('No se pudo delimitar buildTypes.release')
release_body = content[release_start:release_end]
release_body = re.sub(r'(?m)^\s*isMinifyEnabled\s*=.*\n?', '', release_body)
release_body = re.sub(r'(?m)^\s*isShrinkResources\s*=.*\n?', '', release_body)
# Enable release optimization, preserving reflective startup/Room entry points.
release_body += '''
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")'''
rules = root / 'android/app/proguard-rules.pro'
rules.write_text('''
# Startup discovers initializers by name from manifest metadata.
-keep class * implements androidx.startup.Initializer { *; }
-keep class androidx.startup.** { *; }
# Room resolves generated implementations reflectively; preserve names and constructors.
-keep class * extends androidx.room.RoomDatabase { *; }
-keep class androidx.work.impl.WorkDatabase_Impl { *; }
-keep class androidx.work.impl.model.**_Impl { *; }
-keep class androidx.work.impl.WorkDatabase { *; }
-keep class * extends androidx.work.ListenableWorker { public <init>(...); }
-keep class androidx.room.** { *; }
-keep class androidx.work.** { *; }
''', encoding='utf-8')
content = content[:release_start] + release_body + content[release_end:]

build.write_text(content, encoding='utf-8')
original = manifest.read_text(encoding='utf-8')
updated = original.replace('android:label="foto_exacta"', 'android:label="Foto Exacta"')
if updated == original:
    raise SystemExit('No se encontro la etiqueta esperada en AndroidManifest.xml')
# El selector de sistema evita READ_MEDIA_IMAGES/VIDEO; el acceso
# legacy a almacenamiento se limita a versiones anteriores a Android 13.
if 'xmlns:tools=' not in updated:
    updated = updated.replace('<manifest xmlns:android=',
                              '<manifest xmlns:tools="http://schemas.android.com/tools" xmlns:android=', 1)
# AdMob requiere un App ID válido en el AndroidManifest incluso en QA.
# El valor se completa con manifestPlaceholders de Gradle.
if 'com.google.android.gms.ads.APPLICATION_ID' not in updated:
    updated = updated.replace(
        '<application',
        '<application', 1)
    updated, n = re.subn(
        r'(<application\b[^>]*>)',
        lambda m: m.group(1) + '\n        <meta-data android:name="com.google.android.gms.ads.APPLICATION_ID" android:value="${admobAppId}" />',
        updated, count=1, flags=re.DOTALL)
    if n != 1:
        raise SystemExit('No se halló <application> para AdMob')
if 'android.permission.READ_EXTERNAL_STORAGE' not in updated:
    updated = updated.replace('>', '>\n    <uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE" android:maxSdkVersion="32" tools:node="replace" />', 1)
for permission in ('android.permission.INTERNET', 'android.permission.ACCESS_NETWORK_STATE'):
    if permission not in updated:
        updated = re.sub(r'(<manifest\b[^>]*>)', lambda m: m.group(1) + '\n    <uses-permission android:name="' + permission + '" />', updated, count=1, flags=re.DOTALL)
manifest.write_text(updated, encoding='utf-8')
# Icono propio (en lugar del icono por defecto de Flutter).
assets = Path('branding/android_mipmap')
for source in assets.glob('mipmap-*/ic_launcher.png'):
    target = root / 'android/app/src/main/res' / source.parent.name / 'ic_launcher.png'
    target.parent.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(source, target)
print('Android configurado: compileSdk=36, targetSdk=36, minSdk=24, app=Foto Exacta')
