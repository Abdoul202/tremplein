import 'package:dio/dio.dart';

import '../../domain/entities/application.dart';
import '../../domain/entities/interview.dart';
import '../models/application_model.dart';
import '../models/application_page_model.dart';
import '../models/interview_model.dart';

class ApplicationsRemoteDataSource {
  static const String _applicationsPath = '/applications';

  final Dio _dio;

  const ApplicationsRemoteDataSource(this._dio);

  Future<ApplicationModel> apply({
    required String offerId,
    String? cvUrl,
    String? cvKey,
    String? coverLetter,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      _applicationsPath,
      data: <String, dynamic>{
        'offerId': offerId,
        'cvUrl': ?cvUrl,
        'cvKey': ?cvKey,
        'coverLetter': ?coverLetter,
      },
    );
    return _application(response.data);
  }

  Future<ApplicationPageModel> listMine({
    required int page,
    required int limit,
    ApplicationStatus? status,
  }) {
    return _list(
      '$_applicationsPath/mine',
      page: page,
      limit: limit,
      status: status,
    );
  }

  Future<ApplicationPageModel> listCompany({
    required int page,
    required int limit,
    ApplicationStatus? status,
  }) {
    return _list(
      '$_applicationsPath/company',
      page: page,
      limit: limit,
      status: status,
    );
  }

  Future<ApplicationModel> getById(String id) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '$_applicationsPath/$id',
    );
    return _application(response.data);
  }

  Future<ApplicationModel> updateStatus({
    required String id,
    required ApplicationStatus status,
  }) async {
    final response = await _dio.patch<Map<String, dynamic>>(
      '$_applicationsPath/$id/status',
      data: <String, dynamic>{'status': status.name},
    );
    return _application(response.data);
  }

  Future<List<int>> downloadCvBytes(String key) async {
    final response = await _dio.get<List<int>>(
      '/uploads/cv/$key',
      options: Options(responseType: ResponseType.bytes),
    );
    return response.data ?? const <int>[];
  }

  Future<ApplicationPageModel> _list(
    String path, {
    required int page,
    required int limit,
    ApplicationStatus? status,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      path,
      queryParameters: <String, dynamic>{
        'page': page,
        'limit': limit,
        if (status != null) 'status': status.name,
      },
    );
    return ApplicationPageModel.fromJson(
      response.data ?? const <String, dynamic>{},
    );
  }

  ApplicationModel _application(Map<String, dynamic>? data) {
    if (data == null) {
      return ApplicationModel.fromJson(const <String, dynamic>{});
    }
    return ApplicationModel.fromJson(data);
  }
}

class InterviewsRemoteDataSource {
  final Dio _dio;

  const InterviewsRemoteDataSource(this._dio);

  Future<List<InterviewModel>> list(String applicationId) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/applications/$applicationId/interviews',
      queryParameters: <String, dynamic>{'page': 1, 'limit': 50},
    );
    final items = response.data?['items'];
    if (items is! List) {
      return const <InterviewModel>[];
    }
    return items
        .whereType<Map>()
        .map((item) => InterviewModel.fromJson(Map<String, dynamic>.from(item)))
        .toList(growable: false);
  }

  Future<InterviewModel> propose({
    required String applicationId,
    required DateTime scheduledAt,
    required InterviewMode mode,
    String? location,
    String? note,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/applications/$applicationId/interviews',
      data: <String, dynamic>{
        'scheduledAt': scheduledAt.toIso8601String(),
        'mode': mode.name,
        'location': ?location,
        'note': ?note,
      },
    );
    return _interview(response.data);
  }

  Future<InterviewModel> update({
    required String id,
    required InterviewAction action,
  }) async {
    final response = await _dio.patch<Map<String, dynamic>>(
      '/interviews/$id',
      data: <String, dynamic>{'status': action.name},
    );
    return _interview(response.data);
  }

  InterviewModel _interview(Map<String, dynamic>? data) {
    if (data == null) {
      return InterviewModel.fromJson(const <String, dynamic>{});
    }
    return InterviewModel.fromJson(data);
  }
}
