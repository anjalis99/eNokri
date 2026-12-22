import 'package:flutter_test/flutter_test.dart';
import 'package:ohoenokri/app/controllers/home_controller.dart';
import 'package:ohoenokri/app/data/job_category_model.dart';

JobCategory category(int id, {String? childName}) {
  return JobCategory.fromJson({
    'id': id,
    'name': 'Category $id',
    if (childName != null)
      'subcategories': [
        {'id': 100, 'name': childName},
      ],
  });
}

void main() {
  late HomeController home;

  setUp(() {
    home = HomeController();
  });

  tearDown(() {
    home.onClose();
  });

  test('new categories appear in the home preview even when appended by the API', () {
    final initial = List.generate(14, (index) => category(index + 1));
    home.applyCategories(initial);
    expect(home.homeCategoryPreview(14).map((item) => item.id),
        orderedEquals(List.generate(14, (index) => index + 1)));

    home.applyCategories([...initial, category(15)]);
    expect(home.homeCategoryPreview(14).first.id, 15);
    expect(home.allCategories.last.id, 15);

    home.applyCategories(initial);
    expect(home.homeCategoryPreview(14).first.id, 1);

    home.applyCategories([]);
    expect(home.homeCategoryPreview(14), isEmpty);
  });

  test('subcategory changes are applied without changing the parent ID', () {
    home.applyCategories([category(1, childName: 'Existing')]);
    home.applyCategories([category(1, childName: 'Updated')]);

    expect(home.homeCategoryPreview(14).single.subcategories.single.name, 'Updated');
  });
}
