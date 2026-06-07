import 'package:flutter/services.dart';

class CurrencyInputFormatter extends TextInputFormatter {
  static final RegExp _nonDigits = RegExp(r'[^0-9]');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.isEmpty) {
      return TextEditingValue.empty;
    }

    final digitsOnly = onlyCurrencyDigits(newValue.text);

    if (digitsOnly.isEmpty) {
      return TextEditingValue.empty;
    }

    final formatted = formatCurrencyDigits(digitsOnly);

    return newValue.copyWith(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
      composing: TextRange.empty,
    );
  }
}

String onlyCurrencyDigits(String value) {
  return value.replaceAll(CurrencyInputFormatter._nonDigits, '');
}

String formatCurrencyDigits(String digits) {
  if (digits.isEmpty) {
    return '';
  }

  final normalized = digits.replaceFirst(RegExp(r'^0+(?=\d)'), '');
  final buffer = StringBuffer();
  final firstGroupLength = normalized.length % 3 == 0
      ? 3
      : normalized.length % 3;

  for (var i = 0; i < normalized.length; i++) {
    if (i > 0 && (i - firstGroupLength) % 3 == 0) {
      buffer.write('.');
    }
    buffer.write(normalized[i]);
  }

  return buffer.toString();
}

double parseFormattedCurrency(String formatted) {
  final digitsOnly = onlyCurrencyDigits(formatted);
  return double.tryParse(digitsOnly) ?? 0.0;
}

String formatCurrency(double amount) {
  return formatCurrencyDigits(amount.round().toString());
}
