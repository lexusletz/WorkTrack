// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get dashboardTitle => 'Welcome to WorkTrack';

  @override
  String get accumulatedLabel => 'Accumulated';

  @override
  String get remainingLabel => 'Remaining';

  @override
  String get estimatedLabel => 'Estimated';

  @override
  String get targetLabel => 'Target';

  @override
  String get todayLabel => 'Today';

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
  String get hoursWorkedLabel => 'Hours Worked';

  @override
  String get hoursAbbreviation => 'h';

  @override
  String get hoursHintText => '0 = missed / holiday';

  @override
  String get hoursValidationMessage => 'Enter a value between 0 and 24';

  @override
  String get extraDayLabel => 'Extra Day';

  @override
  String get extraDayHint => 'Weekend or overtime';

  @override
  String get notesLabel => 'Notes';

  @override
  String get save => 'Save';

  @override
  String get cancel => 'Cancel';

  @override
  String get clear => 'Clear';

  @override
  String get settingsDialogTitle => 'Settings';

  @override
  String get hourlyRateLabel => 'Hourly Rate';

  @override
  String get hourlyRateValidationMessage => 'Enter a rate greater than 0';

  @override
  String get workingDaysLabel => 'Working Days';

  @override
  String get standardHoursLabel => 'Standard Hours per Day';

  @override
  String get currencySymbolLabel => 'Currency Symbol';

  @override
  String get currencySymbolValidationMessage => 'Enter a currency symbol';

  @override
  String get fontFamilyLabel => 'Font Family';

  @override
  String get devicesTooltip => 'Devices';

  @override
  String get settingsTooltip => 'Settings';

  @override
  String get devicesPlatformNotSupported =>
      'Synchronization not available on this platform';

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
  String get hoursShortLabel => 'Hours';

  @override
  String get dailyLogLabel => 'D-LOG';

  @override
  String get rateLabel => 'Rate';

  @override
  String get perHourAbbreviation => '/h';

  @override
  String get startShiftLabel => 'Start Shift';

  @override
  String get installationDateLabel => 'Installation Date: ';

  @override
  String get expirationDateLabel => 'Expiration Date: ';

  @override
  String get remainingTimeLabel => 'Remaining Time: ';

  @override
  String get aboutLabel => 'About';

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
  String get sectionHourlyRateSubtitle => 'SET YOUR RATE';

  @override
  String get sectionWorkingDaysTitle => '02 • WORKING DAYS';

  @override
  String get sectionWorkingDaysSubtitle => 'CHOOSE WORK DAYS';

  @override
  String get sectionCurrencySymbolTitle => '03 • CURRENCY TYPE';

  @override
  String get sectionCurrencySymbolSubtitle => 'SELECT CURRENCY';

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
}
