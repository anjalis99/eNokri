import 'package:flutter_test/flutter_test.dart';
import 'package:ohoenokri/employer/network/api_client.dart';
import 'package:ohoenokri/employer/repositories/job_repository.dart';

void main() {
  test('combines employer categories with their subcategories', () async {
    final api = _CategoryApi(
      parents: [
        {'id': 2, 'name': 'Retail'},
        {'id': 1, 'name': 'Healthcare'},
      ],
      tree: [
        {
          'id': 1,
          'name': 'Healthcare',
          'subcategories': [
            {'id': 10, 'name': 'Doctor'},
          ],
        },
        {
          'id': 2,
          'name': 'Retail',
          'subcategories': [
            {'id': 20, 'name': 'Cashier'},
          ],
        },
        {'id': 3, 'name': 'Transport', 'subcategories': []},
      ],
    );
    final repo = _CategoryRepository(api);

    final categories = await repo.getCategories(forceRefresh: true);

    expect(api.requests, [
      ('/employer/categories', null),
      ('/employer/categories', 1),
    ]);
    expect(categories.map((category) => category['id']), [2, 1, 3]);
    expect(categories[0]['subcategories'], [
      {'id': 20, 'name': 'Cashier'},
    ]);
    expect(categories[1]['subcategories'], [
      {'id': 10, 'name': 'Doctor'},
    ]);
    expect(categories[2]['subcategories'], isEmpty);
  });

  test('uses the tree when the flat request fails', () async {
    final repo = _CategoryRepository(
      _CategoryApi(
        tree: [
          {
            'id': 1,
            'name': 'Healthcare',
            'subcategories': [
              {'id': 10, 'name': 'Doctor'},
            ],
          },
        ],
      ),
    );

    final categories = await repo.getCategories(forceRefresh: true);

    expect(categories.single['id'], 1);
    expect(categories.single['subcategories'], [
      {'id': 10, 'name': 'Doctor'},
    ]);
  });
}

class _CategoryRepository extends JobRepository {
  _CategoryRepository(this.client);

  @override
  final ApiClient client;
}

class _CategoryApi implements ApiClient {
  _CategoryApi({this.parents, required this.tree});

  final List<Map<String, dynamic>>? parents;
  final List<Map<String, dynamic>> tree;
  final requests = <(String, Object?)>[];

  @override
  Future<dynamic> get(String path, {Map<String, dynamic>? queryParams}) async {
    final treeParam = queryParams?['tree'];
    requests.add((path, treeParam));
    if (treeParam == 1) {
      return {
        'data': {'categories': tree},
      };
    }
    if (parents == null) throw StateError('Category list unavailable');
    return {
      'data': {'items': parents},
    };
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
