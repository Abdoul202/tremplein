import 'package:dio/dio.dart';

import '../../../applications/domain/entities/application.dart';
import '../models/placement_model.dart';

class CoordinatorRemoteDataSource {
  final Dio _dio;

  const CoordinatorRemoteDataSource(this._dio);

  Future<List<PlacementModel>> getPlacements({
    ApplicationStatus? status,
    String? companyId,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/coordinator/placements',
      queryParameters: <String, dynamic>{
        'page': 1,
        'limit': 50,
        if (status != null) 'status': status.name,
        if (companyId != null && companyId.isNotEmpty) 'companyId': companyId,
      },
    );
    final items = response.data?['items'];
    if (items is! List) {
      return const <PlacementModel>[];
    }
    return items
        .whereType<Map>()
        .map((item) => PlacementModel.fromJson(Map<String, dynamic>.from(item)))
        .toList(growable: false);
  }
}
