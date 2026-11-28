import 'package:dio/dio.dart';

import '../../domain/entities/offer_filters.dart';
import '../models/offer_model.dart';

class OffersRemoteDataSource {
  static const String _offersPath = '/offers';

  final Dio _dio;

  const OffersRemoteDataSource(this._dio);

  Future<List<OfferModel>> getOffers({
    required String query,
    OfferFilters filters = const OfferFilters(),
  }) async {
    final parameters = <String, dynamic>{
      'page': 1,
      'limit': 50,
      'sort': '-createdAt',
      if (query.isNotEmpty) 'q': query,
      if (filters.field != null && filters.field!.isNotEmpty)
        'field': filters.field,
      if (filters.city != null && filters.city!.isNotEmpty)
        'city': filters.city,
      if (filters.durationMonths != null)
        'durationMonths': filters.durationMonths,
    };
    final response = await _dio.get<Map<String, dynamic>>(
      _offersPath,
      queryParameters: parameters,
    );
    final data = response.data;
    final items = data?['items'];
    if (items is! List) {
      return const <OfferModel>[];
    }
    return items
        .whereType<Map>()
        .map((item) => OfferModel.fromJson(Map<String, dynamic>.from(item)))
        .toList(growable: false);
  }

  Future<OfferModel> getOfferById(String id) async {
    final response = await _dio.get<Map<String, dynamic>>('$_offersPath/$id');
    final data = response.data;
    if (data is Map<String, dynamic>) {
      return OfferModel.fromJson(data);
    }
    return OfferModel.fromJson(const <String, dynamic>{});
  }
}
