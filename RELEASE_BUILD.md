# BoraScan — Secure Release Build

Build a hardened release APK with Dart obfuscation and split debug symbols:

```bash
flutter build apk --release --obfuscate --split-debug-info=build/debug-info
```

## Notes

- `debugShowCheckedModeBanner` is disabled in release mode via `MaterialApp`.
- Store the `build/debug-info` folder securely if you need to symbolicate crash reports; do not ship it inside the APK.
- Sign the release APK with your own keystore before publishing (replace the debug signing config in `android/app/build.gradle.kts`).
- BoraScan does not declare `INTERNET` permission; it remains offline-first.
- Cleartext HTTP is blocked via `network_security_config.xml`.
