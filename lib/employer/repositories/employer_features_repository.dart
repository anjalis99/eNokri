import '../constants/api_constants.dart';
import '../core/base_repository.dart';
import '../models/common_response_model.dart';
import '../models/employer_about_model.dart';

class EmployerFeaturesRepository extends BaseRepository {
  Future<CommonResponseModel<EmployerAboutModel>> getEmployerAbout() {
    return safeApiCall(() async {
      final res = await client.get(ApiConstants.employerFeatures);
      return CommonResponseModel.fromJson(
        res as Map<String, dynamic>,
        (data) {
          if (data is! Map) return null;
          return EmployerAboutModel.fromJson(Map<String, dynamic>.from(data));
        },
      );
    });
  }
}
