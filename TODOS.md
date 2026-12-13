# TODOs / FIXMEs

## `lib/features/preferences/widgets/options_section.dart:44`
- **Type:** TODO
- **Description:** Add an animation when the remote-failed status section appears, so it doesn't just pop in.

## `android/app/build.gradle.kts` — `targetSdk`
- **Type:** TODO
- **Description:** Subir `targetSdk` a 37 (hoy se queda en `flutter.targetSdkVersion`, 36) y revisar en ese momento el comportamiento en runtime: edge-to-edge obligatorio, cambios en `POST_NOTIFICATIONS` y cualquier ajuste de permisos que introduzca la API 37. `compileSdk = 37` ya está fijado por requisito de los plugins, pero `targetSdk` cambia comportamiento y se aborda aparte.

## `android/app/build.gradle.kts` — firma de release
- **Type:** TODO
- **Description:** Firmar el release con un keystore propio en lugar de las debug keys (`signingConfigs.getByName("debug")`). Requiere secretos en CI y decidir la rotación de la firma publicada.

## `.github/workflows/ci.yml` — build de APK en PRs
- **Type:** TODO
- **Description:** Añadir un job que compile el APK (`flutter build apk --debug`) en pull requests y pushes a `main`. Hoy el APK solo se compila en tags `v*`, por eso el CI no detectó que la construcción de Android estaba rota (#41).
