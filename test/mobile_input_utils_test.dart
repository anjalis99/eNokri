import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ohoenokri/app/utils/mobile_input_utils.dart';

void main() {
  TextEditingValue format(TextEditingValue oldValue, TextEditingValue newValue) {
    final digits = FilteringTextInputFormatter.digitsOnly
        .formatEditUpdate(oldValue, newValue);
    return LengthLimitingTextInputFormatter(10)
        .formatEditUpdate(oldValue, digits);
  }

  test('an eleventh digit does not replace the first digit', () {
    const oldValue = TextEditingValue(
      text: '9876543210',
      selection: TextSelection.collapsed(offset: 10),
    );
    const newValue = TextEditingValue(
      text: '98765432101',
      selection: TextSelection.collapsed(offset: 11),
    );
    expect(format(oldValue, newValue).text, '9876543210');
  });

  test('paste keeps the first ten digits and rejects letters', () {
    const empty = TextEditingValue();
    const pasted = TextEditingValue(
      text: '98765a43210199',
      selection: TextSelection.collapsed(offset: 14),
    );
    expect(format(empty, pasted).text, '9876543210');
  });

  test('formatter preserves the editing cursor instead of moving it to end', () {
    const oldValue = TextEditingValue(
      text: '987620',
      selection: TextSelection.collapsed(offset: 4),
    );
    const newValue = TextEditingValue(
      text: '9876520',
      selection: TextSelection.collapsed(offset: 5),
    );
    expect(format(oldValue, newValue).selection.baseOffset, 5);
  });

  test('overlong unprefixed mobile is rejected rather than taking last ten', () {
    expect(MobileInputUtils.finalizeIndianMobile('19876543210'), isEmpty);
    expect(MobileInputUtils.finalizeIndianMobile('9180000000'), '9180000000');
  });
}
