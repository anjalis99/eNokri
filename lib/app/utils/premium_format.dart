import 'package:intl/intl.dart';

import '../data/premium_models.dart';
import 'app_utils.dart';

class PremiumFormat {
  PremiumFormat._();

  /// `dd MMM yyyy`, or the raw value when it isn't a date.
  static String date(String? value) {
    final parsed = parsePremiumDate(value);
    if (parsed == null) return value?.trim() ?? '';
    return AppUtils.formatDate(parsed, format: 'dd MMM yyyy');
  }

  static String dateTime(String? value) {
    final parsed = parsePremiumDate(value);
    if (parsed == null) return value?.trim() ?? '';
    return AppUtils.formatDateTime(parsed, format: 'dd MMM yyyy, hh:mm a');
  }

  /// History rows have no `formatted_price`, only `amount` + `currency`.
  static String amount(double amount, String currency) {
    final number = NumberFormat('#,##0.00', 'en_IN').format(amount);
    return currency.toUpperCase() == 'INR' ? '₹$number' : '$currency $number';
  }
}
