import '../strings/app_strings.dart';

const List<String> _weekdays = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

const List<String> _months = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

const List<String> _monthsShort = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

String formatIsoDate(DateTime dt) {
  final y = dt.year.toString().padLeft(4, '0');
  final m = dt.month.toString().padLeft(2, '0');
  final d = dt.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

DateTime? parseIsoDate(String iso) {
  final parts = iso.trim().split('-');
  if (parts.length != 3) return null;
  final y = int.tryParse(parts[0]);
  final m = int.tryParse(parts[1]);
  final d = int.tryParse(parts[2]);
  if (y == null || m == null || d == null || m < 1 || m > 12 || d < 1 || d > 31) {
    return null;
  }
  return DateTime(y, m, d);
}

String formatShortIsoDate(String iso) {
  final dt = parseIsoDate(iso);
  if (dt == null) return iso;
  final month = _monthsShort[(dt.month - 1).clamp(0, 11)];
  return '${dt.day} $month ${dt.year}';
}

String formatDayMonthIsoDate(String iso) {
  final dt = parseIsoDate(iso);
  if (dt == null) return iso;
  final month = _months[(dt.month - 1).clamp(0, 11)];
  return '${dt.day} $month';
}

/// Formats a mark/score cleanly for display (e.g., 14 -> '14', 14.5 -> '14.5', 12.67 -> '12.67').
String formatMarkNumber(double value) {
  final fixed = value.toStringAsFixed(2);
  if (fixed.endsWith('.00')) {
    return fixed.substring(0, fixed.length - 3);
  }
  if (fixed.endsWith('0')) {
    return fixed.substring(0, fixed.length - 1);
  }
  return fixed;
}

/// Formats a report card average to exact 2 decimals (e.g., 12.43).
String formatFixedTwo(double value) => value.toStringAsFixed(2);

String formatLongDate(DateTime dt) {
  final weekday = _weekdays[(dt.weekday - 1).clamp(0, 6)];
  final month = _months[(dt.month - 1).clamp(0, 11)];
  return '$weekday, ${dt.day} $month ${dt.year}';
}

String formatTime24(DateTime dt) {
  final hh = dt.hour.toString().padLeft(2, '0');
  final mm = dt.minute.toString().padLeft(2, '0');
  return '$hh:$mm';
}

String greetingForHour(int hour) {
  if (hour < 12) return AppStrings.greetingMorning;
  if (hour < 17) return AppStrings.greetingAfternoon;
  return AppStrings.greetingEvening;
}

String initialsFromName(String firstName, String lastName) {
  final f = firstName.trim().isNotEmpty ? firstName.trim()[0] : '';
  final l = lastName.trim().isNotEmpty ? lastName.trim()[0] : '';
  final combined = '$f$l'.toUpperCase();
  return combined.isEmpty ? '?' : combined;
}
