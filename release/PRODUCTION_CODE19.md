# Foto Exacta 1.0.2 (code 19) — release candidate

## Production ad units
- Banner (bottom): ca-app-pub-2506564165861733/6194181635
- Interstitial (post-successful-save): ca-app-pub-2506564165861733/5006025371
- App Open (cold-launch cover only): ca-app-pub-2506564165861733/5491280539

The native application ID, signing keystore, passwords, and privacy-policy URL
are injected from protected GitHub Actions secrets. No private credentials
should be committed. The release build must pass Flutter analysis, widget
tests, AAB signing, and ZIP/JAR signature verification.

## Release safety
- AAB versionName 1.0.2, versionCode 19; targetSdk 36, minSdk 24.
- App Open is consent-gated, preloaded, limited to a short initial cover.
- Interstitial only after user acknowledges successful photo saving.
- Full-screen cooldown prevents rapid successive formats.
- Release currently uses conservative R8 settings due to a prior reported
  WorkManager/Room startup regression; test R8 separately before enabling.
- Play Console device-compatibility changes and upload-key matching
  must be reviewed before going live.
- Production access remains subject to Play Console account eligibility.
