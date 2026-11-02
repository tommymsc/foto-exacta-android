#!/usr/bin/env python3
"""Configura los parametros Android sin depender de modificaciones manuales."""
from pathlib import Path
import re
import sys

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
build.write_text(content, encoding='utf-8')
original = manifest.read_text(encoding='utf-8')
updated = original.replace('android:label="foto_exacta"', 'android:label="Foto Exacta"')
if updated == original:
    raise SystemExit('No se encontro la etiqueta esperada en AndroidManifest.xml')
manifest.write_text(updated, encoding='utf-8')
print('Android configurado: compileSdk=36, targetSdk=36, minSdk=24, app=Foto Exacta')
