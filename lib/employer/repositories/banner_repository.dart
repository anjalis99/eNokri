import '../constants/api_constants.dart';
import '../core/base_repository.dart';
import '../models/banner_model.dart';
import '../models/common_response_model.dart';

class BannerRepository extends BaseRepository {
  /// [type] — `employer` | `user` | `null` (all active)
  Future<CommonResponseModel<List<BannerModel>>> getBanners({
    String? type = 'employer',
  }) {
    return safeApiCall(() async {
      final res = await client.get(
        ApiConstants.banners,
        queryParams: type == null || type.isEmpty ? null : {'type': type},
      );
      return CommonResponseModel.fromJson(
        res as Map<String, dynamic>,
        (data) {
          if (data is! Map) return <BannerModel>[];
          final map = Map<String, dynamic>.from(data);
          final items = map['items'] as List<dynamic>? ?? [];
          return items
              .whereType<Map>()
              .map((e) => BannerModel.fromJson(Map<String, dynamic>.from(e)))
              .toList();
        },
      );
    });
  }
}
