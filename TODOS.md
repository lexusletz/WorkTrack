# TODOs / FIXMEs

## `lib/features/preferences/widgets/options_section.dart:44`
- **Type:** TODO
- **Description:** Add an animation when the remote-failed status section appears, so it doesn't just pop in.

## `android/app/build.gradle.kts:29` — `targetSdk`
- **Type:** TODO
- **Description:** Revisar las release notes de la API 37 y decidir si se sincroniza `targetSdk` (hoy se queda en `flutter.targetSdkVersion`, 36). `compileSdk = 37` ya está fijado por requisito de los plugins, pero `targetSdk` cambia comportamiento, así que hay que evaluar el comportamiento en runtime antes de subirlo.

## `android/app/build.gradle.kts` — firma de release
- **Type:** TODO
- **Description:** Firmar el release con un keystore propio en lugar de las debug keys (`signingConfigs.getByName("debug")`). Requiere secretos en CI y decidir la rotación de la firma publicada. El TODO inline que motiva esta entrada está en `android/app/build.gradle.kts:40`.

## `.github/workflows/ci.yml` — build de APK en PRs
- **Type:** TODO
- **Description:** Añadir un job que compile el APK (`flutter build apk --debug`) en pull requests y pushes a `main`. Hoy el APK solo se compila en tags `v*`, por eso el CI no detectó que la construcción de Android estaba rota (#41).

## `android/app/src/main/AndroidManifest.xml` — notificaciones programadas en Android
- **Type:** TODO
- **Description:** El guardado de notificaciones ya no revienta el arranque en Android (settings por plataforma + inicializadores no fatales, #41), pero programar recordatorios de verdad sigue sin estar soportado. Solo hace falta si se decide que Android programe notificaciones: añadir los receivers `ScheduledNotificationReceiver` y `ScheduledNotificationBootReceiver`, los permisos `RECEIVE_BOOT_COMPLETED`, `SCHEDULE_EXACT_ALARM`/`USE_EXACT_ALARM` (y pedir el permiso de alarmas exactas en runtime en API 31+), y un `res/raw/keep.xml` que retenga `@mipmap/ic_launcher` bajo R8 para que el recurso del icono no se elimine. `POST_NOTIFICATIONS` **no** hay que declararlo: lo aporta `flutter_local_notifications` (verificado en el APK).

## `lib/core/notifications/installation_providers.dart:8` — flujo de instalación iOS-only
- **Type:** TODO
- **Description:** El flujo de instalación (y con él el recordatorio de reinstalación) es iOS-only: en Android `Platform.isIOS` devuelve `false` (quien devuelve `null` es el provider, que sale antes por esa rama), así que `NotificationScheduler` nunca programa nada allí. Si se habilita en Android, revisar el permiso `POST_NOTIFICATIONS` en runtime (API 33+) y los canales de notificación (`reinstall_reminder`) antes de activarlo.

## `lib/core/notifications/notification_repository.dart:98` — canal Android `reinstall_reminder`
- **Type:** TODO
- **Description:** El canal se crea con el id `reinstall_reminder`, el nombre `Reinstall reminder` y una descripción en inglés. Android fija la importancia y el comportamiento del canal al crearlo, así que esos textos conviene tenerlos bien desde el principio (recrear el canal con el mismo id solo actualiza nombre/descripción, no la importancia). Si Android llega a programar recordatorios de verdad, mover nombre y descripción a l10n en el punto de creación y decidir si se cambia el id para regenerar el canal en dispositivos que ya lo tengan.

## `lib/main.dart:98` — `_preloadGoogleFonts` tras un fallo
- **Type:** TODO
- **Description:** El preload ya no bloquea el primer frame y tiene timeout de 5 s, pero `google_fonts` limpia la caché cuando una descarga falla: cada arranque vuelve a intentar la descarga desde cero. Si se confirma que es un coste recurrente en redes lentas, considerar una caché negativa (recordar el fallo hasta el siguiente arranque/versión) o servir la fuente desde `assets/` en vez de la red.

## `pubspec.yaml` — plugins que aplican su propio KGP
- **Type:** TODO
- **Description:** `android_package_installer` 0.0.3 y `flutter_file_downloader` 2.1.1 traen su propio Kotlin Gradle Plugin (`org.jetbrains.kotlin:kotlin-gradle-plugin:1.8.22` y `apply plugin: "kotlin-android"` respectivamente) en lugar de usar el del proyecto, así que Flutter avisa en el build de Android de que fallarán en el futuro con el toolchain actual. Ambos están ya en su última versión publicada, así que no hay actualización disponible: hace falta un fork o un reemplazo, o esperar a que los mantenedores los actualicen.
