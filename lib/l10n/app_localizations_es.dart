// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get dashboardTitle => 'Bienvenido a WorkTrack';

  @override
  String get accumulatedLabel => 'Acumulado';

  @override
  String get remainingLabel => 'Restante';

  @override
  String get estimatedLabel => 'Estimado';

  @override
  String get targetLabel => 'Objetivo';

  @override
  String get todayLabel => 'Hoy';

  @override
  String get selectADayLabel => 'Seleccionar un día para registrar horas';

  @override
  String get monShort => 'Lun';

  @override
  String get tueShort => 'Mar';

  @override
  String get wedShort => 'Mié';

  @override
  String get thuShort => 'Jue';

  @override
  String get friShort => 'Vie';

  @override
  String get satShort => 'Sáb';

  @override
  String get sunShort => 'Dom';

  @override
  String get hoursWorkedLabel => 'Horas Trabajadas';

  @override
  String get hoursAbbreviation => 'h';

  @override
  String get hoursHintText => '0 = Faltado / Vacaciones';

  @override
  String get hoursValidationMessage => 'Ingresa un valor entre 0 y 24';

  @override
  String get extraDayLabel => 'Día extra';

  @override
  String get extraDayHint => 'Fin de semana o tiempo extra';

  @override
  String get notesLabel => 'Notas';

  @override
  String get save => 'Guardar';

  @override
  String get cancel => 'Cancelar';

  @override
  String get clear => 'Limpiar';

  @override
  String get settingsDialogTitle => 'Configuración';

  @override
  String get hourlyRateLabel => 'Precio por hora';

  @override
  String get hourlyRateValidationMessage => 'Ingresa un precio mayor a 0';

  @override
  String get workingDaysLabel => 'Días a trabajar';

  @override
  String get standardHoursLabel => 'Número de horas por día';

  @override
  String get fontFamilyLabel => 'Tipo de letra';

  @override
  String get devicesTooltip => 'Dispositivos';

  @override
  String get settingsTooltip => 'Ajustes';

  @override
  String get devicesPlatformNotSupported =>
      'Sincronización no disponible para esta plataforma';

  @override
  String updateDialogTitle(String version) {
    return 'Actualización disponible - $version';
  }

  @override
  String get goalLabel => 'OBJETIVO';

  @override
  String get projectionLabel => 'proyección';

  @override
  String get remainingDaysLabel => 'd';

  @override
  String get hoursShortLabel => 'Horas';

  @override
  String get dailyLogLabel => 'D-LOG';

  @override
  String get rateLabel => 'Tarifa';

  @override
  String get perHourAbbreviation => '/h';

  @override
  String get startShiftLabel => 'Iniciar Turno';

  @override
  String get installationDateLabel => 'Fecha de instalación: ';

  @override
  String get expirationDateLabel => 'Fecha de expiración: ';

  @override
  String get remainingTimeLabel => 'Tiempo restante: ';

  @override
  String get aboutLabel => 'Acerca de';

  @override
  String get sideloadExpiringSoonTitle => 'Sideload por expirar';

  @override
  String get sideloadExpiringSoonBody =>
      'Tu sideload de WorkTrack expirará mañana. Vuelve a instalar mediante USB desde tu Mac para seguir usando la app.';

  @override
  String get sideloadExpiredTitle => 'Sideload expirado';

  @override
  String get sideloadExpiredBody =>
      'Tu sideload de WorkTrack ha expirado. Vuelve a instalar mediante USB desde tu Mac para seguir usando la app.';

  @override
  String get sectionHourlyRateTitle => '01 • PRECIO POR HORA';

  @override
  String get hourlyRateFlowTitle => 'Calculadora de precio por hora';

  @override
  String get hourlyRateFlowExplanationTitle =>
      '¿Por qué calcular un precio por hora?';

  @override
  String get hourlyRateFlowExplanationParagraph1 =>
      'Permite estimar cuánto ganarás al final del mes, para revisar si vale la pena tomar vacaciones o no en ciertos días.';

  @override
  String get hourlyRateFlowExplanationParagraph2 =>
      'Lo derivamos de las ganancias del mes pasado divididas entre las horas realmente trabajadas, ajustado por la seguridad social.';

  @override
  String get hourlyRateFlowExplanationBullet1 =>
      'Introduce las ganancias totales del mes pasado.';

  @override
  String get hourlyRateFlowExplanationBullet2 =>
      'Introduce las horas trabajadas ese mes.';

  @override
  String get hourlyRateFlowExplanationBullet3 =>
      'Restamos la seguridad social y dividimos entre las horas.';

  @override
  String get hourlyRateFlowFormulaEarnings => 'Ganancias';

  @override
  String get hourlyRateFlowFormulaSocialSecurity => 'Seguridad social';

  @override
  String get hourlyRateFlowFormulaHours => 'Horas';

  @override
  String get hourlyRateFlowFormulaSemantics =>
      'Fórmula: ganancias menos seguridad social, dividido entre horas';

  @override
  String get hourlyRateFlowNext => 'Siguiente';

  @override
  String get earningsLabel => 'Ganancias del mes pasado';

  @override
  String get hourlyRateFlowHoursLabel => 'Horas trabajadas';

  @override
  String get socialSecurityLabel => 'Seguridad social %';

  @override
  String get computedRateLabel => 'Precio calculado';

  @override
  String get applyRateButton => 'Aplicar';

  @override
  String get hourlyRateFlowOpenButton => 'Calcular desde ganancias';

  @override
  String get calcInvalidNumber =>
      'Introduce un número válido, con un único separador decimal';

  @override
  String get calcMustBePositive => 'Debe ser mayor que 0';

  @override
  String get calcSocialSecurityRange =>
      'Introduce un porcentaje entre 0 y 99,99';

  @override
  String get calcSocialSecurityRequired =>
      'Introduce un porcentaje (0 si no aplica)';

  @override
  String get calcRateNotComputable =>
      'Estos valores no permiten calcular una tarifa válida. Revisa el importe y las horas';

  @override
  String get calcSocialSecurityHelper => 'Pon 0 si no aplica';

  @override
  String get calcSummaryIncomplete => 'Completa los campos para ver tu tarifa';

  @override
  String get calcRateTooSmall =>
      'La tarifa se redondea a 0,00; introduce un importe mayor o menos horas';

  @override
  String get calcNoThousandsSeparator =>
      'No uses separador de miles, escribe 1000 en lugar de 1.000';

  @override
  String get sectionHourlyRateSubtitle => 'CANTIDAD GANADA CADA HORA';

  @override
  String get sectionWorkingDaysTitle => '02 • DIAS DE TRABAJO';

  @override
  String get sectionWorkingDaysSubtitle => 'QUE DIAS TRABAJAS';

  @override
  String get settingsBackLabel => 'ATRAS';

  @override
  String get settingsSaveLabel => 'GUARDAR CAMBIOS';

  @override
  String get preferencesSaveLocalFailed =>
      'No se pudieron guardar las preferencias en este dispositivo.';

  @override
  String get preferencesSaveRemoteFailed =>
      'Se guardó en este dispositivo, pero no se pudo sincronizar con el servidor.';

  @override
  String get preferencesSaveSynced => 'Preferencias guardadas.';

  @override
  String get preferencesNotSynced => 'Sin sincronizar';

  @override
  String get preferencesLoadFailed => 'No se pudieron cargar los ajustes';

  @override
  String get settingsRetryLabel => 'Reintentar';

  @override
  String get equivalentLabel => 'EQUIVALE A';

  @override
  String get confirmLabel => 'CONFIRMAR';

  @override
  String get errorSavingWorkLog => 'Error al guardar el registro';

  @override
  String get savedLabel => 'Guardado';

  @override
  String get hoursLabel => 'HORAS';

  @override
  String get madeWithLabel => 'HECHO CON ♥ POR JORDY PINOS';

  @override
  String versionLabel(String version) {
    return 'VERSIÓN V$version';
  }

  @override
  String updateDialogBody(String version) {
    return 'La versión $version está disponible. ¿Deseas actualizar ahora?';
  }

  @override
  String get updateLaterLabel => 'Más tarde';

  @override
  String get updateNowLabel => 'Actualizar ahora';

  @override
  String get appTextFieldClear => 'Borrar';
}
