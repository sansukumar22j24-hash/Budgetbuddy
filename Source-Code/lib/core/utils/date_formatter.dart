/// Strict DD/MM/YYYY date formatting and parsing helpers.
abstract final class DateFormatter {
  static String formatDdMmYyyy(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year.toString().padLeft(4, '0');
    return '$day/$month/$year';
  }

  static DateTime? parseDdMmYyyy(String input) {
    final match = RegExp(r'^(\d{2})/(\d{2})/(\d{4})$').firstMatch(input.trim());
    if (match == null) {
      return null;
    }
    final day = int.parse(match.group(1)!);
    final month = int.parse(match.group(2)!);
    final year = int.parse(match.group(3)!);
    if (month < 1 || month > 12 || day < 1 || day > 31) {
      return null;
    }
    final parsed = DateTime(year, month, day);
    // Reject impossible calendar dates such as 31/02/2026.
    if (parsed.year != year || parsed.month != month || parsed.day != day) {
      return null;
    }
    return parsed;
  }

  static String formatWeekRange(DateTime start, DateTime end) {
    return '${formatDdMmYyyy(start)} - ${formatDdMmYyyy(end)}';
  }
}
