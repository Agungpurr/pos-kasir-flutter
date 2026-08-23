import 'package:intl/intl.dart';

class DateFormatter {
  static String formatDateTime(DateTime dateTime) {
    return DateFormat('dd MMM yyyy, HH:mm', 'id_ID').format(dateTime);
  }

  static String formatDateOnly(DateTime dateTime) {
    return DateFormat('dd MMMM yyyy', 'id_ID').format(dateTime);
  }

  static String formatTimeOnly(DateTime dateTime) {
    return DateFormat('HH:mm', 'id_ID').format(dateTime);
  }

  static String formatForDb(DateTime dateTime) {
    return dateTime.toIso8601String();
  }

  static DateTime parseFromDb(String isoString) {
    return DateTime.tryParse(isoString) ?? DateTime.now();
  }
}
