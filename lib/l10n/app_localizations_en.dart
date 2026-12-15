// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get remainingLabel => 'Remaining';

  @override
  String get estimatedLabel => 'Estimated';

  @override
  String get selectADayLabel => 'Select a day to log hours';

  @override
  String get monShort => 'Mon';

  @override
  String get tueShort => 'Tue';

  @override
  String get wedShort => 'Wed';

  @override
  String get thuShort => 'Thu';

  @override
  String get friShort => 'Fri';

  @override
  String get satShort => 'Sat';

  @override
  String get sunShort => 'Sun';

  @override
  String get hourlyRateValidationMessage => 'Enter a rate greater than 0';

  @override
  String updateDialogTitle(String version) {
    return 'Update Available - $version';
  }

  @override
  String get goalLabel => 'GOAL';

  @override
  String get projectionLabel => 'projection';

  @override
  String get remainingDaysLabel => 'd';

  @override
  String get sideloadExpiringSoonTitle => 'Sideload Expiring Soon';

  @override
  String get sideloadExpiringSoonBody =>
      'Your WorkTrack sideload will expire tomorrow. Reinstall via USB from your Mac to continue using the app.';

  @override
  String get sideloadExpiredTitle => 'Sideload Expired';

  @override
  String get sideloadExpiredBody =>
      'Your WorkTrack sideload has expired. Reinstall via USB from your Mac to continue using the app.';

  @override
  String get sectionHourlyRateTitle => '01 • HOURLY RATE';

  @override
  String get hourlyRateFlowTitle => 'Hourly rate calculator';

  @override
  String get hourlyRateFlowExplanationTitle => 'Why compute an hourly rate?';

  @override
  String get hourlyRateFlowExplanationParagraph1 =>
      'This allows estimating how much you will earn by the end of the month, so you can decide whether certain days are worth taking as vacation.';

  @override
  String get hourlyRateFlowExplanationParagraph2 =>
      'We derive it from your last month\'s earnings divided by the hours you actually worked, adjusted for social security.';

  @override
  String get hourlyRateFlowExplanationBullet1 =>
      'Enter last month\'s total earnings.';

  @override
  String get hourlyRateFlowExplanationBullet2 =>
      'Enter the hours you worked that month.';

  @override
  String get hourlyRateFlowExplanationBullet3 =>
      'We subtract social security and divide by hours.';

  @override
  String get hourlyRateFlowFormulaEarnings => 'Earnings';

  @override
  String get hourlyRateFlowFormulaSocialSecurity => 'Social security';

  @override
  String get hourlyRateFlowFormulaHours => 'Hours';

  @override
  String get hourlyRateFlowFormulaSemantics =>
      'Formula: earnings minus social security, divided by hours';

  @override
  String get hourlyRateFlowNext => 'Next';

  @override
  String get earningsLabel => 'Last month earnings';

  @override
  String get hourlyRateFlowHoursLabel => 'Hours worked';

  @override
  String get socialSecurityLabel => 'Social security %';

  @override
  String get computedRateLabel => 'Computed rate';

  @override
  String get applyRateButton => 'Apply';

  @override
  String get hourlyRateFlowOpenButton => 'Calculate from earnings';

  @override
  String get calcInvalidNumber =>
      'Enter a valid number, with a single decimal separator';

  @override
  String get calcMustBePositive => 'Must be greater than 0';

  @override
  String get calcSocialSecurityRange =>
      'Enter a percentage between 0 and 99.99';

  @override
  String get calcSocialSecurityRequired =>
      'Enter a percentage (0 if it doesn\'t apply)';

  @override
  String get calcRateNotComputable =>
      'These values can\'t produce a valid rate. Check the amount and hours';

  @override
  String get calcSocialSecurityHelper => 'Enter 0 if it doesn\'t apply';

  @override
  String get calcSummaryIncomplete =>
      'Complete the fields above to see your rate';

  @override
  String get calcRateTooSmall =>
      'The rate rounds to 0.00, enter a higher amount or fewer hours';

  @override
  String get calcNoThousandsSeparator =>
      'Don\'t use a thousands separator, enter 1000 instead of 1.000';

  @override
  String get sectionHourlyRateSubtitle => 'SET YOUR RATE';

  @override
  String get sectionWorkingDaysTitle => '02 • WORKING DAYS';

  @override
  String get sectionWorkingDaysSubtitle => 'CHOOSE WORK DAYS';

  @override
  String get settingsBackLabel => 'BACK';

  @override
  String get settingsSaveLabel => 'SAVE CHANGES';

  @override
  String get preferencesSaveLocalFailed =>
      'Couldn\'t save preferences on this device.';

  @override
  String get preferencesSaveRemoteFailed =>
      'Saved on this device, but couldn\'t sync with the server.';

  @override
  String get preferencesSaveSynced => 'Preferences saved.';

  @override
  String get preferencesNotSynced => 'Not synced';

  @override
  String get preferencesLoadFailed => 'Couldn\'t load settings';

  @override
  String get settingsRetryLabel => 'Retry';

  @override
  String get equivalentLabel => 'EQUIVALENT TO';

  @override
  String get confirmLabel => 'CONFIRM';

  @override
  String get errorSavingWorkLog => 'Error saving work log';

  @override
  String get savedLabel => 'Saved';

  @override
  String get hoursLabel => 'HOURS';

  @override
  String get madeWithLabel => 'MADE WITH ♥ BY JORDY PINOS';

  @override
  String versionLabel(String version) {
    return 'VERSION V$version';
  }

  @override
  String updateDialogBody(String version) {
    return 'Version $version is available. Do you want to update now?';
  }

  @override
  String get updateLaterLabel => 'Later';

  @override
  String get updateNowLabel => 'Update now';

  @override
  String get changelogTitle => 'What\'s new';

  @override
  String get changelogDismiss => 'OK';
}
