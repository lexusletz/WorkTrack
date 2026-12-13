# TODOs / FIXMEs

## `lib/features/preferences/widgets/options_section.dart:44`
- **Type:** TODO
- **Description:** Add an animation when the remote-failed status section appears, so it doesn't just pop in.

## `android/app/build.gradle.kts:66` — `targetSdk`
- **Type:** TODO
- **Description:** Revisar las release notes de la API 37 y decidir si se sincroniza `targetSdk` (hoy se queda en `flutter.targetSdkVersion`, 36). `compileSdk = 37` ya está fijado por requisito de los plugins, pero `targetSdk` cambia comportamiento, así que hay que evaluar el comportamiento en runtime antes de subirlo.

## `.github/workflows/ci.yml` — build de APK en PRs
- **Type:** TODO
- **Description:** Añadir un job que compile el APK (`flutter build apk --debug`) en pull requests y pushes a `main`. Hoy el APK solo se compila en tags `v*`, por eso el CI no detectó que la construcción de Android estaba rota (#41).

## `.github/workflows/ci.yml` — versiones de las GitHub Actions
- **Type:** TODO
- **Description:** El workflow mantiene `actions/checkout@v4`, `actions/setup-java@v3` y `subosito/flutter-action@v2`. Revisar sus últimas versiones mayores y actualizarlas en un cambio aparte, verificado contra el pin de Flutter `3.50.1` y el toolchain de Android. No se actualizan aquí para no mezclar el endurecimiento de la firma con una migración de CI.

## `android/app/src/main/AndroidManifest.xml` — notificaciones programadas en Android
- **Type:** TODO
- **Description:** El guardado de notificaciones ya no revienta el arranque en Android (settings por plataforma + inicializadores no fatales, #41), pero programar recordatorios de verdad sigue sin estar soportado. Solo hace falta si se decide que Android programe notificaciones: añadir los receivers `ScheduledNotificationReceiver` y `ScheduledNotificationBootReceiver`, los permisos `RECEIVE_BOOT_COMPLETED`, `SCHEDULE_EXACT_ALARM`/`USE_EXACT_ALARM` (y pedir el permiso de alarmas exactas en runtime en API 31+), y un `res/raw/keep.xml` que retenga `@mipmap/ic_launcher` bajo R8 para que el recurso del icono no se elimine. `POST_NOTIFICATIONS` **no** hay que declararlo: lo aporta `flutter_local_notifications` (verificado en el APK).

## `lib/core/notifications/installation_providers.dart:8` — flujo de instalación iOS-only
- **Type:** TODO
- **Description:** El flujo de instalación (y con él el recordatorio de reinstalación) es iOS-only: en Android `Platform.isIOS` devuelve `false` (quien devuelve `null` es el provider, que sale antes por esa rama), así que `NotificationScheduler` nunca programa nada allí. Si se habilita en Android, revisar el permiso `POST_NOTIFICATIONS` en runtime (API 33+) y los canales de notificación (`reinstall_reminder`) antes de activarlo.

## `lib/core/notifications/installation_providers.dart:26` — dueño único de `expiration_timestamp`
- **Type:** TODO
- **Description:** La clave `expiration_timestamp` (`NotificationRepository.expirationTimestampKey`) tiene hoy dos escritores: el provider iOS la preescribe en cada arranque y el repositorio la escribe tras programar. Como el provider escribe exactamente el mismo `expirationTime` que luego calcularía el scheduler, el guard del repositorio devuelve antes de programar y el recordatorio **nunca llega a programarse** en iOS (bug preexistente, no se corrige en #41 porque activaría permisos). Decidir un único dueño de la clave y si el recordatorio debe programarse de verdad en iOS: si sí, el provider no debe preescribirla y el permiso de notificaciones debe pedirse en un momento elegido por producto.
- **Consecuencia:** arreglarlo implica pedir `Permission.notification` al arrancar (el `NotificationScheduler` corre tras el primer frame y el repositorio pide permiso si no está concedido), y eso es una decisión de producto sobre onboarding.

## `lib/core/notifications/notification_repository.dart:91` — canal Android `reinstall_reminder`
- **Type:** TODO
- **Description:** El canal se crea con el id `reinstall_reminder`, el nombre `Reinstall reminder` y una descripción en inglés. Android fija la importancia y el comportamiento del canal al crearlo, así que esos textos conviene tenerlos bien desde el principio (recrear el canal con el mismo id solo actualiza nombre/descripción, no la importancia). Si Android llega a programar recordatorios de verdad, mover nombre y descripción a l10n en el punto de creación y decidir si se cambia el id para regenerar el canal en dispositivos que ya lo tengan.

## `lib/main.dart:55` — preload de `google_fonts` tras un fallo
- **Type:** TODO
- **Description:** El preload se espera (`await`) para no crashear en debug/Impeller (#41) y tiene timeout de 5 s, así que el peor caso ya está acotado. Cuando una descarga falla, `google_fonts` no borra la caché en disco: simplemente no llegó a guardar la fuente, de modo que cada arranque vuelve a intentar la descarga desde cero. Si se confirma que es un coste recurrente en redes lentas, considerar una caché negativa (recordar el fallo hasta el siguiente arranque/versión) o servir la fuente desde `assets/` en vez de la red.

## `lib/main.dart:55` — carrera del engine con la descarga de fuentes en debug/Impeller
- **Type:** TODO
- **Description:** Arrancar la descarga de `google_fonts` en paralelo con el primer frame produce un SIGSEGV nativo en `libflutter.so` en builds debug + Impeller (16/30 arranques en Pixel_10/API 37; 0/15 esperando la descarga, #41). Release no está afectado. Mientras no se investigue la carrera del engine, el preload se queda esperado y **no** debe volver a ser fire-and-forget. Candidatos: abrir un issue aparte para reproducirlo con un motor más nuevo o mover el preload a un `addPostFrameCallback` (y validar con la misma matriz de arranques).

## `pubspec.yaml` — plugins que aplican su propio KGP
- **Type:** TODO
- **Description:** `android_package_installer` 0.0.3 y `flutter_file_downloader` 2.1.1 traen su propio Kotlin Gradle Plugin (`org.jetbrains.kotlin:kotlin-gradle-plugin:1.8.22` y `apply plugin: "kotlin-android"` respectivamente) en lugar de usar el del proyecto, así que Flutter avisa en el build de Android de que fallarán en el futuro con el toolchain actual. Ambos están ya en su última versión publicada, así que no hay actualización disponible: hace falta un fork o un reemplazo, o esperar a que los mantenedores los actualicen.

## `test/core/notifications/` — cobertura del guard de `NotificationScheduler`
- **Type:** TODO
- **Description:** `NotificationScheduler` envuelve `scheduleReinstallReminder` en `runNonFatal` (#41), pero ningún test monta el widget ni fuerza `installationTimestampProvider` con un valor, así que quitar ese guard deja la suite en verde (mutación verificada). Añadir un widget test con `installationTimestampProvider` sobrescrito y un camino que falle (permiso/plugin) para fijar que el error no escapa, cuando exista una costura inyectable para el repositorio.

## Release — export/import de datos (#43)
- **Type:** TODO (**riesgo de release**)
- **Description:** WorkTrack no tiene exportación/importación de worklogs ni ajustes (#43). Cualquier release que obligue a desinstalar (como la migración de firma de 1.1.0) implica que el usuario pierde sus datos locales. Hasta que #43 aterrice, revisar en cada tag si la actualización requiere reinstalar y documentarlo en `docs/release-notes/<tag>.md`; no dar por hecho que el backup automático de Android protege los datos.

## Release — updater ante una firma distinta o errores de instalación (#44)
- **Type:** TODO (**riesgo de release**)
- **Description:** `UpdaterRepository.downloadNewVersion` descarga el APK y llama a `AndroidPackageInstaller.installApk` sin comprobar la firma del paquete y sin tratar los errores de instalación (p. ej. `INSTALL_FAILED_UPDATE_INCOMPATIBLE` cuando la firma cambió): el fallo solo queda en el log y el usuario no recibe ninguna guía. #44 cubre detectarlo y ofrecer desinstalar/reinstalar. Hasta entonces, el aviso de migración del diálogo es meramente informativo: verificar la firma del APK en cada release y anotar este riesgo en las notas de la versión.

## Ajustes de UI pendientes (issues #45–#49)
- **#45** — Dashboard usable al escalado máximo (1.3): revisar overflow y recortes en móvil y anchas.
- **#46** — `AppTextField` no centra el texto verticalmente en Android (caja 48 px).
- **#47** — En anchas, el editor de día debe abrirse como hoja inferior, no como panel lateral fijo.
- **#48** — Dashboard ancho 30/70 (cantidades izquierda, calendario a toda altura). **Diseño en Figma primero y validación del usuario antes de implementar.**
- **#49** — No forzar paisaje en pantallas anchas; permitir cambio según la orientación del dispositivo.
