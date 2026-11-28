import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/applications/data/datasources/applications_remote_data_source.dart';
import '../../features/applications/data/repositories/applications_repository_impl.dart';
import '../../features/applications/data/repositories/interviews_repository_impl.dart';
import '../../features/applications/domain/repositories/applications_repository.dart';
import '../../features/applications/domain/repositories/interviews_repository.dart';
import '../../features/applications/presentation/bloc/application_detail_bloc.dart';
import '../../features/applications/presentation/bloc/application_list_bloc.dart';
import '../../features/applications/presentation/cubit/apply_cubit.dart';
import '../../features/auth/data/datasources/auth_remote_data_source.dart';
import '../../features/auth/data/repositories/auth_repository_impl.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/auth/presentation/bloc/auth_event.dart';
import '../../features/coordinator/data/datasources/coordinator_remote_data_source.dart';
import '../../features/coordinator/data/repositories/placement_repository_impl.dart';
import '../../features/coordinator/domain/repositories/placement_repository.dart';
import '../../features/coordinator/presentation/bloc/placement_bloc.dart';
import '../../features/offers/data/datasources/offers_local_data_source.dart';
import '../../features/offers/data/datasources/offers_remote_data_source.dart';
import '../../features/offers/data/repositories/offers_repository_impl.dart';
import '../../features/offers/domain/repositories/offers_repository.dart';
import '../../features/offers/presentation/bloc/my_offers_bloc.dart';
import '../../features/offers/presentation/bloc/offer_list_bloc.dart';
import '../../features/offers/presentation/cubit/offer_detail_cubit.dart';
import '../../features/offers/presentation/cubit/offer_form_cubit.dart';
import '../../features/recruiter/presentation/bloc/pipeline_board_bloc.dart';
import '../../features/recruiter/presentation/bloc/pipeline_bloc.dart';
import '../../features/recruiter/presentation/cubit/interview_cubit.dart';
import '../../features/upload/data/datasources/cv_file_picker_data_source.dart';
import '../../features/upload/data/datasources/upload_remote_data_source.dart';
import '../../features/upload/data/repositories/upload_repository_impl.dart';
import '../../features/upload/domain/repositories/upload_repository.dart';
import '../../features/upload/presentation/cubit/cv_upload_cubit.dart';
import '../network/api_client.dart';
import '../storage/offers_cache.dart';
import '../storage/token_storage.dart';

final GetIt getIt = GetIt.instance;

Future<void> configureDependencies() async {
  await getIt.reset();

  final tokenStorage = TokenStorage(const FlutterSecureStorage());
  final preferences = await SharedPreferences.getInstance();
  final offersCache = OffersCache(preferences);
  final apiClient = ApiClient(tokenStorage: tokenStorage);

  getIt
    ..registerSingleton<TokenStorage>(tokenStorage)
    ..registerSingleton<OffersCache>(offersCache)
    ..registerSingleton<ApiClient>(apiClient)
    ..registerLazySingleton<AuthRemoteDataSource>(
      () => AuthRemoteDataSource(apiClient.dio),
    )
    ..registerLazySingleton<OffersRemoteDataSource>(
      () => OffersRemoteDataSource(apiClient.dio),
    )
    ..registerLazySingleton<ApplicationsRemoteDataSource>(
      () => ApplicationsRemoteDataSource(apiClient.dio),
    )
    ..registerLazySingleton<InterviewsRemoteDataSource>(
      () => InterviewsRemoteDataSource(apiClient.dio),
    )
    ..registerLazySingleton<CoordinatorRemoteDataSource>(
      () => CoordinatorRemoteDataSource(apiClient.dio),
    )
    ..registerLazySingleton<OffersLocalDataSource>(
      () => OffersLocalDataSource(offersCache),
    )
    ..registerLazySingleton<AuthRepository>(
      () => AuthRepositoryImpl(
        remoteDataSource: getIt<AuthRemoteDataSource>(),
        tokenStorage: getIt<TokenStorage>(),
        apiClient: getIt<ApiClient>(),
      ),
    )
    ..registerLazySingleton<OffersRepository>(
      () => OffersRepositoryImpl(
        remoteDataSource: getIt<OffersRemoteDataSource>(),
        localDataSource: getIt<OffersLocalDataSource>(),
      ),
    )
    ..registerLazySingleton<ApplicationsRepository>(
      () => ApplicationsRepositoryImpl(getIt<ApplicationsRemoteDataSource>()),
    )
    ..registerLazySingleton<InterviewsRepository>(
      () => InterviewsRepositoryImpl(getIt<InterviewsRemoteDataSource>()),
    )
    ..registerLazySingleton<PlacementRepository>(
      () => PlacementRepositoryImpl(getIt<CoordinatorRemoteDataSource>()),
    )
    ..registerLazySingleton<CvFilePickerDataSource>(
      () => CvFilePickerDataSource(),
    )
    ..registerLazySingleton<UploadRemoteDataSource>(
      () => UploadRemoteDataSource(apiClient.dio),
    )
    ..registerLazySingleton<UploadRepository>(
      () => UploadRepositoryImpl(
        pickerDataSource: getIt<CvFilePickerDataSource>(),
        remoteDataSource: getIt<UploadRemoteDataSource>(),
      ),
    )
    ..registerLazySingleton<AuthBloc>(
      () => AuthBloc(authRepository: getIt<AuthRepository>()),
    )
    ..registerFactory<OfferListBloc>(
      () => OfferListBloc(offersRepository: getIt<OffersRepository>()),
    )
    ..registerFactory<OfferDetailCubit>(
      () => OfferDetailCubit(offersRepository: getIt<OffersRepository>()),
    )
    ..registerFactory<OfferFormCubit>(
      () => OfferFormCubit(getIt<OffersRepository>()),
    )
    ..registerFactory<MyOffersBloc>(
      () => MyOffersBloc(getIt<OffersRepository>()),
    )
    ..registerFactory<ApplicationListBloc>(
      () => ApplicationListBloc(getIt<ApplicationsRepository>()),
    )
    ..registerFactory<ApplicationDetailBloc>(
      () => ApplicationDetailBloc(getIt<ApplicationsRepository>()),
    )
    ..registerFactory<ApplyCubit>(
      () => ApplyCubit(getIt<ApplicationsRepository>()),
    )
    ..registerFactory<PipelineBloc>(
      () => PipelineBloc(getIt<ApplicationsRepository>()),
    )
    ..registerFactory<PipelineBoardBloc>(
      () => PipelineBoardBloc(getIt<ApplicationsRepository>()),
    )
    ..registerFactory<InterviewCubit>(
      () => InterviewCubit(getIt<InterviewsRepository>()),
    )
    ..registerFactory<PlacementBloc>(
      () => PlacementBloc(getIt<PlacementRepository>()),
    )
    ..registerFactory<CvUploadCubit>(
      () => CvUploadCubit(getIt<UploadRepository>()),
    );

  apiClient.onUnauthorized = () {
    getIt<AuthBloc>().add(const AuthSessionExpired());
  };
}
