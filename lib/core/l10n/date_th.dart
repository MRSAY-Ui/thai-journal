/// Thai date formatting & Buddhist Era (พ.ศ.) conversion
/// (PLAN.md Section 1 - date_th.dart).
///
/// พ.ศ. = ค.ศ. + 543 (Buddhist Era = Gregorian year + 543).
library;

/// Full Thai month names.
const List<String> kThaiMonths = <String>[
  'มกราคม',
  'กุมภาพันธ์',
  'มีนาคม',
  'เมษายน',
  'พฤษภาคม',
  'มิถุนายน',
  'กรกฎาคม',
  'สิงหาคม',
  'กันยายน',
  'ตุลาคม',
  'พฤศจิกายน',
  'ธันวาคม',
];

/// Short Thai month names.
const List<String> kThaiMonthsShort = <String>[
  'ม.ค.',
  'ก.พ.',
  'มี.ค.',
  'เม.ย.',
  'พ.ค.',
  'มิ.ย.',
  'ก.ค.',
  'ส.ค.',
  'ก.ย.',
  'ต.ค.',
  'พ.ย.',
  'ธ.ค.',
];

/// Thai weekday names (Monday-first, matching the calendar layout).
const List<String> kThaiWeekdays = <String>[
  'จันทร์',
  'อังคาร',
  'พุธ',
  'พฤหัสบดี',
  'ศุกร์',
  'เสาร์',
  'อาทิตย์',
];

/// Converts a Gregorian year to the Buddhist Era (พ.ศ.).
int toBuddhistEraYear(int gregorianYear) => gregorianYear + 543;

/// Converts a Gregorian [DateTime] year to the Buddhist Era (พ.ศ.).
int buddhistYear(DateTime date) => toBuddhistEraYear(date.year);

/// Formats a date as `16 สิงหาคม 2569` (Thai month name + พ.ศ. year).
String thaiDate(DateTime date, {bool buddhistEra = true}) {
  final int year = buddhistEra ? buddhistYear(date) : date.year;
  return '${date.day} ${kThaiMonths[date.month - 1]} $year';
}

/// Formats a date as `16 ส.ค. 2569` (short Thai month + พ.ศ. year).
String thaiDateShort(DateTime date, {bool buddhistEra = true}) {
  final int year = buddhistEra ? buddhistYear(date) : date.year;
  return '${date.day} ${kThaiMonthsShort[date.month - 1]} $year';
}

/// Formats a date as `วันจันทร์ที่ 16 สิงหาคม 2569`.
String thaiDateFull(DateTime date, {bool buddhistEra = true}) {
  final int year = buddhistEra ? buddhistYear(date) : date.year;
  // DateTime.weekday: 1=Mon ... 7=Sun -> Monday-first index 0..6.
  final String weekday = kThaiWeekdays[date.weekday - 1];
  return 'วัน$weekdayที่ ${date.day} ${kThaiMonths[date.month - 1]} $year';
}

/// Formats a time as `14:30` (Thai apps commonly use 24-hour clock).
String thaiTime(DateTime date) {
  final String hh = date.hour.toString().padLeft(2, '0');
  final String mm = date.minute.toString().padLeft(2, '0');
  return '$hh:$mm';
}

/// Formats a full timestamp as `16 ส.ค. 2569 14:30`.
String thaiDateTime(DateTime date, {bool buddhistEra = true}) =>
    '${thaiDateShort(date, buddhistEra: buddhistEra)} ${thaiTime(date)}';
