import 'package:flutter/foundation.dart';

class CurrencyService {
  // Base rates expressed as PKR per 1 unit of currency
  static const Map<String, double> _pkrRates = {
    'PKR': 1.0,
    'EUR': 305.0,
    'USD': 278.0,
    'GBP': 352.0,
    'AED': 76.0,
    'SAR': 74.0,
    'INR': 3.3,
    'CAD': 200.0,
    'AUD': 181.0,
    'JPY': 1.85,
    'CNY': 38.5,
  };

  static double convert(double amount, String fromCode, String toCode) {
    final from = fromCode.toUpperCase();
    final to = toCode.toUpperCase();
    final fromRate = _pkrRates[from] ?? 1.0;
    final toRate = _pkrRates[to] ?? 1.0;
    if (fromRate <= 0 || toRate <= 0) return amount;
    final amountInPkr = amount * fromRate;
    return amountInPkr / toRate;
  }

  static String symbol(String code) {
    switch (code.toUpperCase()) {
      case 'PKR':
        return 'Rs';
      case 'USD':
        return '\$';
      case 'EUR':
        return '€';
      case 'GBP':
        return '£';
      case 'AED':
        return 'د.إ';
      case 'SAR':
        return 'ر.س';
      case 'INR':
        return '₹';
      case 'CAD':
      case 'AUD':
        return '\$';
      case 'JPY':
        return '¥';
      case 'CNY':
        return '¥';
      default:
        return code.toUpperCase();
    }
  }
}

