/// Exact integer-paise Indian Rupee (INR) formatter without floating-point math.
abstract final class CurrencyFormatter {
  static const int paisePerRupee = 100;

  static String _groupIndianInteger(int value) {
    final digits = value.abs().toString();
    if (digits.length <= 3) {
      return digits;
    }
    final lastThree = digits.substring(digits.length - 3);
    var rest = digits.substring(0, digits.length - 3);
    final groups = <String>[];
    while (rest.length > 2) {
      groups.add(rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) {
      groups.add(rest);
    }
    return '${groups.reversed.join(',')},$lastThree';
  }

  /// Formats integer paise in Indian numbering style, e.g. `₹12,34,567.50`.
  ///
  /// When [includeDecimals] is null, decimals appear only when `paise % 100 != 0`.
  static String formatPaise(int paise, {bool? includeDecimals}) {
    final sign = paise < 0 ? '-' : '';
    final absPaise = paise.abs();
    final rupees = absPaise ~/ paisePerRupee;
    final remPaise = absPaise % paisePerRupee;
    final grouped = _groupIndianInteger(rupees);
    final showDecimals = includeDecimals ?? (remPaise != 0);
    if (showDecimals) {
      final padded = remPaise.toString().padLeft(2, '0');
      return '$sign₹$grouped.$padded';
    }
    return '$sign₹$grouped';
  }

  /// Parses user-entered INR strings (e.g. `"5,000.50"`, `"₹2850"`) to exact integer paise.
  ///
  /// Returns `null` if invalid or if more than 2 decimal places are provided.
  static int? parseRupeesToPaise(String input, {bool allowNegative = false}) {
    final cleaned = input.replaceAll('₹', '').replaceAll(',', '').trim();
    if (cleaned.isEmpty) {
      return null;
    }
    final match = RegExp(r'^(-)?(\d+)(?:\.(\d{1,2}))?$').firstMatch(cleaned);
    if (match == null) {
      return null;
    }
    final isNegative = match.group(1) != null;
    if (isNegative && !allowNegative) {
      return null;
    }
    final rupees = int.tryParse(match.group(2)!);
    if (rupees == null) {
      return null;
    }
    final fracRaw = match.group(3) ?? '';
    final paisePart = fracRaw.isEmpty
        ? 0
        : int.parse(fracRaw.padRight(2, '0'));
    final total = rupees * paisePerRupee + paisePart;
    return isNegative ? -total : total;
  }
}
