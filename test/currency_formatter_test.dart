import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rindi_app/utils/currency_formatter.dart';

void main() {
  group('CurrencyInputFormatter', () {
    test('formats digits with Vietnamese thousand separators', () {
      expect(formatCurrencyDigits('450000'), '450.000');
      expect(formatCurrency(1250000), '1.250.000');
      expect(parseFormattedCurrency('1.250.000₫'), 1250000);
    });

    test('keeps cursor at the end for normal price entry', () {
      final formatter = CurrencyInputFormatter();
      final result = formatter.formatEditUpdate(
        const TextEditingValue(
          text: '45000',
          selection: TextSelection.collapsed(offset: 5),
        ),
        const TextEditingValue(
          text: '450000',
          selection: TextSelection.collapsed(offset: 6),
        ),
      );

      expect(result.text, '450.000');
      expect(result.selection.baseOffset, result.text.length);
    });

    test('backspace deletes digits from right to left', () {
      final formatter = CurrencyInputFormatter();
      final result = formatter.formatEditUpdate(
        const TextEditingValue(
          text: '450.000',
          selection: TextSelection.collapsed(offset: 7),
        ),
        const TextEditingValue(
          text: '450.00',
          selection: TextSelection.collapsed(offset: 6),
        ),
      );

      expect(result.text, '45.000');
      expect(result.selection.baseOffset, result.text.length);
    });

    test(
      'clears text, cursor, and composing range when Telex leaves no digits',
      () {
        final formatter = CurrencyInputFormatter();
        final result = formatter.formatEditUpdate(
          const TextEditingValue(
            text: '22.000',
            selection: TextSelection.collapsed(offset: 6),
          ),
          const TextEditingValue(
            text: 'đ',
            selection: TextSelection.collapsed(offset: 1),
            composing: TextRange(start: 0, end: 1),
          ),
        );

        expect(result, TextEditingValue.empty);
      },
    );

    test('clears stale composing data when deleting all digits', () {
      final formatter = CurrencyInputFormatter();
      final result = formatter.formatEditUpdate(
        const TextEditingValue(
          text: '22.000',
          selection: TextSelection.collapsed(offset: 6),
        ),
        const TextEditingValue(
          selection: TextSelection.collapsed(offset: 0),
          composing: TextRange(start: 0, end: 0),
        ),
      );

      expect(result, TextEditingValue.empty);
    });
  });
}
