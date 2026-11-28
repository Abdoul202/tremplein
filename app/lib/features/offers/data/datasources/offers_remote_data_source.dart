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

  Future<OfferModel> createOffer({
    required String title,
    required String field,
    required String city,
    required int durationMonths,
    required String description,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      _offersPath,
      data: <String, dynamic>{
        'title': title,
        'field': field,
        'city': city,
        'durationMonths': durationMonths,
        'description': description,
      },
    );
    return OfferModel.fromJson(response.data ?? const <String, dynamic>{});
  }

  Future<List<OfferModel>> listMine() async {
    final response = await _dio.get<Map<String, dynamic>>(
      _offersPath,
      queryParameters: <String, dynamic>{'page': 1, 'limit': 50, 'mine': 1},
    );
    final items = response.data?['items'];
    if (items is! List) {
      return const <OfferModel>[];
    }
    return items
        .whereType<Map>()
        .map((item) => OfferModel.fromJson(Map<String, dynamic>.from(item)))
        .toList(growable: false);
  }

  Future<OfferModel> closeOffer(String id) async {
    final response = await _dio.patch<Map<String, dynamic>>(
      '$_offersPath/$id',
      data: <String, dynamic>{'status': 'closed'},
    );
    return OfferModel.fromJson(response.data ?? const <String, dynamic>{});
  }
}
