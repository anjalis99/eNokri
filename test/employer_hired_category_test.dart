import 'package:flutter_test/flutter_test.dart';
import 'package:ohoenokri/employer/models/hired_employer_model.dart';

void main() {
  test('Hired Staff list and detail show the parent category', () {
    final payload = {
      'id': 42,
      'category': {'id': 7, 'name': 'Healthcare'},
      'subcategory': {'id': 9, 'name': 'Doctor'},
    };
    expect(HiredEmployerModel.fromJson(payload).categoryLabel, 'Healthcare');
    expect(
      HiredEmployerModel.fromDetailJson({'hire': payload}).categoryLabel,
      'Healthcare',
    );
  });

  test('explicit parent name wins over a category label from the cache', () {
    final item = HiredEmployerModel.fromJson({
      'category': 'Doctor',
      'category_name_parent': 'Healthcare',
    });
    expect(item.categoryLabel, 'Healthcare');
  });

  test('detail preserves the list category when it only sends a subcategory', () {
    final item = HiredEmployerModel.fromJson({'category': 'Healthcare'});
    final detail = HiredEmployerModel.fromDetailJson({
      'hire': {
        'category': 'Doctor',
        'subcategory': {'name': 'Doctor'},
      },
    });
    expect(detail.categoryLabel, isEmpty);
    expect(item.mergeWith(detail).categoryLabel, 'Healthcare');
  });

  test('the parent nested under a subcategory can supply the category', () {
    final item = HiredEmployerModel.fromJson({
      'subcategory': {
        'name': 'Doctor',
        'parent': {'name': 'Healthcare'},
      },
    });
    expect(item.categoryLabel, 'Healthcare');
  });
}
