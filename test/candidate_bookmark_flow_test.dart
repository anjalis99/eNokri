import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:ohoenokri/employer/modules/candidates/application_detail_controller.dart';
import 'package:ohoenokri/employer/modules/saved_candidates/saved_candidates_screen.dart';
import 'package:ohoenokri/employer/network/api_client.dart';
import 'package:ohoenokri/employer/repositories/candidate_repository.dart';
import 'package:ohoenokri/employer/repositories/profile_repository.dart';
import 'package:ohoenokri/employer/routes/app_routes.dart';
import 'package:ohoenokri/employer/utils/candidate_bookmark_identity.dart';

void main() {
  tearDown(Get.reset);

  testWidgets('three saved candidates are loaded and unsave changes one row', (
    tester,
  ) async {
    final api = _BookmarkApi();
    final bookmarkRepo = _CandidateRepository(api);
    final controller = SavedCandidatesController(repository: _ProfileRepository(api));

    for (final userId in ['11', '22', '33']) {
      final result = await bookmarkRepo.saveApplicationCandidate(userId);
      expect(result.success, isTrue);
    }

    await tester.pumpWidget(
      GetMaterialApp(
        home: Scaffold(
          body: TextButton(
            onPressed: () => controller.openCandidateDetail(controller.candidates[1]),
            child: const Text('Open middle candidate'),
          ),
        ),
        getPages: [
          GetPage(
            name: AppRoutes.applicationDetail,
            page: () {
              final detail = Get.put<ApplicationDetailController>(_Detail(bookmarkRepo));
              return Scaffold(
                body: Obx(() => TextButton(
                  onPressed: detail.isSavingBookmark.value ? null : detail.toggleSave,
                  child: Text(detail.isSaved.value ? 'Unsave' : 'Save'),
                )),
              );
            },
          ),
        ],
      ),
    );
    await controller.loadCandidates();
    expect(controller.hasMore.value, isTrue);
    await controller.loadMore();
    await controller.loadMore();

    Iterable<String> listed() => controller.candidates.map(candidateBookmarkUserId);
    expect(listed(), ['11', '22', '33']);
    expect(controller.hasMore.value, isFalse);

    await tester.tap(find.text('Open middle candidate'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Unsave'));
    await tester.pumpAndSettle();

    expect(api.removals, ['22']);
    expect(listed(), ['11', '33']);
    expect(api.saved, {'11', '33'});

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(listed(), ['11', '22', '33']);
    expect(api.saved, {'11', '22', '33'});
    expect(api.saves, ['11', '22', '33', '22']);
    controller.onClose();
  });

  test('bookmark identity uses the nested seeker ID instead of the bookmark row ID', () {
    expect(
      candidateBookmarkUserId({
        'id': 41,
        'candidate_id': 900,
        'user_id': 900,
        'user': {'id': 22},
      }),
      '22',
    );
    expect(candidateBookmarkUserId({'id': 41}), isEmpty);
    const flat = {'id': 22, 'full_name': 'Saved candidate'};
    expect(candidateBookmarkUserId(flat), isEmpty);
    expect(candidateBookmarkUserId(flat, savedProfile: true), '22');
    expect(
      candidateBookmarkUserId(
        {...flat, 'bookmark_id': 22},
        savedProfile: true,
      ),
      isEmpty,
    );
  });
}

class _Detail extends ApplicationDetailController {
  _Detail(CandidateRepository repo) : super(repository: repo);

  @override
  void showSuccess(String message) {}
}

class _CandidateRepository extends CandidateRepository {
  _CandidateRepository(this.client);

  @override
  final ApiClient client;
}

class _ProfileRepository extends ProfileRepository {
  _ProfileRepository(this.client);

  @override
  final ApiClient client;
}

class _BookmarkApi implements ApiClient {
  final saved = <String>{};
  final saves = <String>[];
  final removals = <String>[];

  @override
  Future<dynamic> get(String path, {Map<String, dynamic>? queryParams}) async {
    if (path != '/employer/saved-candidates') {
      return {'success': true, 'data': {'is_saved': true}};
    }
    final page = queryParams?['page'] as int? ?? 1;
    return {
      'success': true,
      'data': {
        'candidates': {
          'last_page': saved.length,
          'data': [
            for (final id in saved.skip(page - 1).take(1))
              if (id == '22')
                {'id': int.parse(id), 'full_name': 'Candidate $id'}
              else
                {
                  'id': 99,
                  'user_id': 900,
                  'user': {'id': int.parse(id)},
                  'full_name': 'Candidate $id',
                },
          ],
        },
      },
    };
  }

  @override
  Future<dynamic> post(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParams,
  }) async {
    final id = path.split('/').last;
    saves.add(id);
    saved.add(id);
    return {'success': true, 'data': true};
  }

  @override
  Future<dynamic> delete(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParams,
  }) async {
    final id = path.split('/').last;
    removals.add(id);
    saved.remove(id);
    return null;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
