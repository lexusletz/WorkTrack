import 'package:intl/intl.dart';

class AppDateUtils {
  static String getFormattedDate(DateTime date, {String? locale}) {
    return DateFormat('d.MM.yyyy • EEE', locale ?? 'es').format(date).toUpperCase();
  }
}