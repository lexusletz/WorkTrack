# Handoff — estado y siguientes pasos

> Actualizado: 15 de diciembre de 2026. Punto de partida para una nueva sesión.

## Estado actual

- **Rama:** `main`, sincronizada con `origin/main`, en `b886945`. Árbol limpio, CI en verde.
- **Verificación:** `flutter analyze` sin issues, **220 tests**, `./tool/verify.sh` OK.
- **Última release:** `v1.1.0` (tag `eb443c6`, APK `worktrack_v1.1.0.apk` firmado con keystore propio, `version.json` en `v1.1.0`).
- **`pubspec.yaml`:** `1.1.0+19`.
- **Sin publicar:** `main` tiene 8 commits posteriores al tag: ajustes #45–#49 (dashboard 1.3, centrado `AppTextField`, hoja inferior en anchas, layout 30/70, orientación libre), hoja a 560 centrada con margen mínimo de 24 px, gap de 14 px entre columnas y portrait tablet compacto. Próxima versión natural: **`1.1.1`** (`1.1.1+20`).
- **Issues abiertos:** solo **#43** y **#44**. Cerrados: #41, #42, #45–#49.
- **Figma:** archivo WorkTrack (`MI2XOVO2cQuCDjz8srx4AU`), dos páginas (`Components`, `Screens`) con secciones. `Dashboard / Wide` (`35:192`) tiene 7 frames: 1024×768, 1280×800, 1.3, hoja inferior, 600×800 portrait con márgenes, y dos portrait 800×1280.

## Cómo publicar la próxima release (1.1.1)

1. Subir `pubspec.yaml` a `1.1.1+20`.
2. Añadir entrada `1.1.1` en `lib/core/changelog/changelog.dart` (en/es) y, si hay aviso de upgrade, `docs/release-notes/v1.1.1.md`.
3. `./tool/verify.sh`, `flutter build apk --release`, comprobar `apksigner` (`CN=WorkTrack`, SHA-256 `81:E5:83:…:5D:95`) y `aapt2` (`versionCode=20`, `versionName=1.1.1`).
4. Commit y push a `main`; esperar CI verde.
5. `git tag -a v1.1.1 -m "WorkTrack v1.1.1" && git push origin v1.1.1`.
6. Seguir el workflow: firma, verificación, notas, release con APK y commit automático de `version.json`.

**Firma (imprescindible):**

- Keystore: `~/keystores/worktrack-release.jks`; contraseña: `~/keystores/worktrack-release.pw`; `android/key.properties` local (ignorado por git).
- Secretos de GitHub: `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`.
- Fingerprint SHA-256: `81:E5:83:8A:45:31:39:62:40:B9:0B:D1:C3:8E:7C:A5:9D:B3:6A:30:65:5F:E4:1F:79:FA:83:49:94:5E:5D:95`.
- Runbook completo: `docs/release-signing.md`. Si se pierde el keystore no se pueden publicar actualizaciones instalables.

**Nota de migración:** las instalaciones ≤1.0.17 están firmadas con otra clave; hay que desinstalar y reinstalar (se pierden worklogs y ajustes). Solo pueden enterarse por las notas de release.

## Tareas pendientes

### Prioridad alta

- **#43 — Exportar/importar datos locales.** JSON con `schemaVersion`, `appVersion`, `exportedAt`, `worklogs` y `preferences` (`settings.v1`). Importar con validación, reemplazo o fusión (decidir), sin tocar datos si el archivo es inválido. Selector del sistema. Tests de round-trip, archivo inválido y versión desconocida. Es la mitigación real de la migración de firma y de futuros cambios.
- **#44 — Updater ante firma distinta y errores de instalación.** Hoy `AndroidPackageInstaller.installApk` falla en silencio (solo log). Distinguir `INSTALL_FAILED_UPDATE_INCOMPATIBLE`, permiso denegado, APK corrupto y otros; mostrar diálogo accionable (desinstalar/reinstalar, enlazar con #43). Opcional: comparar certificados del APK descargado antes de instalar. Test con fake del servicio de instalación.

### Prioridad media (release e infraestructura)

- Añadir job de CI que compile `flutter build apk --debug` en PRs y pushes a `main` (hoy solo se compila en tags; por eso no se detectó la rotura de #41).
- Actualizar GitHub Actions deprecadas: `actions/checkout@v4`, `actions/setup-java@v3`, `subosito/flutter-action@v2` (Node 20).
- Evaluar `targetSdk 37` (hoy 36): revisar release notes de API 37 y comportamiento en runtime antes de sincronizar.
- `android_package_installer` 0.0.3 y `flutter_file_downloader` 2.1.1 aplican su propio KGP; Flutter avisa de que fallarán en el futuro. Requieren fork, reemplazo o actualización de los mantenedores.

### Notificaciones y arranque

- **Recordatorio iOS nunca se programa:** `installation_providers.dart` preescribe `expiration_timestamp` y el repositorio sale por el guard. Decidir dueño único de la clave y si debe programarse de verdad; si sí, el permiso de notificaciones debe pedirse en un momento elegido por producto.
- Android: si se activa la programación, añadir receivers (`ScheduledNotificationReceiver`, `ScheduledNotificationBootReceiver`), `RECEIVE_BOOT_COMPLETED`, `SCHEDULE_EXACT_ALARM`/`USE_EXACT_ALARM`, `res/raw/keep.xml` y localizar el canal `reinstall_reminder` (hoy en inglés e inmutable al crearlo).
- Falta widget test del guard de `NotificationScheduler` (mutación de quitar `runNonFatal` deja la suite verde).
- **`google_fonts`:** el preload se espera (`await`, timeout 5 s) porque en fire-and-forget provocaba `SIGSEGV` nativo en debug + Impeller (16/30 arranques en API 37). Investigar la carrera del engine o probar `addPostFrameCallback` con la misma matriz de arranques; alternativa: empaquetar Geologica en `assets/` y quitar la dependencia de red al arrancar.
- Un fallo de descarga de fuentes no se cachea: cada arranque lo reintenta. Valorar caché negativa.

### Prioridad baja / calidad

- Animación de entrada de la sección de error remoto en `options_section.dart`.
- Mover `ChangelogHost` (UI + diálogo) de `lib/core` a `lib/features` y sacar su copy a l10n (cuerpo del changelog en `changelog.dart`, label de `friendly_error_view.dart`).
- Unificar parsers de versión (`Version.parse` estricto en changelog vs `VersionInfo` tolerante en updater).
- Contraste del divisor de la tarjeta de fórmula (2,97:1, justo por debajo de 3:1) y borde de ajustes / días no laborables (revisar con diseño).
- Los tests usan `AppLocalizations.localizationsDelegates` (de `flutter_localizations`) y no los de `material_ui`; con locale `es` fallan en tests. Homogeneizar el harness.
- En portrait del Figma el calendario estira celdas para llenar el alto; el código mantiene `childAspectRatio: 1.15` (decisión aceptada). Si se quiere paridad visual exacta, ajustar Figma o código.
- `flutter create .` revierte `compileSdk = 37`, versiones del toolchain y `.gitignore` de Android: reaplicar (ver AGENTS.md y `docs/release-signing.md`).
- `Release notes`: mantener `docs/release-notes/<tag>.md` para avisos de upgrade.

## Entorno de pruebas

- Emuladores: `Pixel_10` (1080×2424 @420 dpi) y **`WorkTrack_Tablet`** (2560×1600 @320 dpi = 1280×800 lógicos, API 37, arranca en landscape).
  - Lanzar: `~/Library/Android/sdk/emulator/emulator -avd WorkTrack_Tablet`
  - ADB: `~/Library/Android/sdk/platform-tools/adb` (no está en PATH por defecto).
- Simulador iOS: iPhone 18 Pro (id `BC73C254-A213-436C-B794-4C19EE06FC61`), integration test `integration_test/calculator_flow_test.dart`.
- El usuario pide no ejecutar emulador/simulador salvo que lo indique.

## Ideas / backlog abierto (no comprometido)

- 1.1.1 con los ajustes ya en `main` y, después, 1.2.0 con #43 + #44.
- Comparar firma del APK descargado con la app instalada en el updater (detección temprana).
- Exportación con cifrado opcional o copia automática programada.
- Revisar si `targetSdk 37` obliga a edge-to-edge y permisos de notificaciones.
- Explorar `flutter test integration_test` en CI con un emulador headless (coste alto; valorar).
- Revisar accesibilidad restante: contraste de divisores y textos secundarios; `POST_NOTIFICATIONS` ya lo aporta el plugin.

## Convenciones que no deben olvidarse

- Flujo obligatorio por tarea: **architect → developer → tester → reviewer** (AGENTS.md).
- El agente **nunca fusiona PRs** sin autorización expresa; nunca hace `git push --force`.
- `material_ui` / `cupertino_ui` en vez de `flutter/material.dart`; imports relativos en `lib/`; l10n en ARB en+es + `flutter gen-l10n` (no editar generados).
- Tests sin paquetes de mocks: fakes manuales y overrides de Riverpod.
- Commits convencionales; releases solo por tag `vX.Y.Z` en `main`.
- No tocar `version.json` a mano, ni `WorkLogAdapter(typeId 0)`, ni la clave `settings.v1`.
- Figma: archivo único `WorkTrack`; solo colores de la app; todo cambio de diseño lo valida el usuario antes de implementar.
