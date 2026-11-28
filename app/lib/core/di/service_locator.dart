import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/auth/data/datasources/auth_remote_data_source.dart';
import '../../features/auth/data/repositories/auth_repository_impl.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/auth/presentation/bloc/auth_event.dart';
import '../../features/offers/data/datasources/offers_local_data_source.dart';
import '../../features/offers/data/datasources/offers_remote_data_source.dart';
import '../../features/offers/data/repositories/offers_repository_impl.dart';
import '../../features/offers/domain/repositories/offers_repository.dart';
import '../../features/offers/presentation/bloc/offer_list_bloc.dart';
import '../../features/offers/presentation/cubit/offer_detail_cubit.dart';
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
    ..registerLazySingleton<AuthBloc>(
      () => AuthBloc(authRepository: getIt<AuthRepository>()),
    )
    ..registerFactory<OfferListBloc>(
      () => OfferListBloc(offersRepository: getIt<OffersRepository>()),
    )
    ..registerFactory<OfferDetailCubit>(
      () => OfferDetailCubit(offersRepository: getIt<OffersRepository>()),
    );

  apiClient.onUnauthorized = () {
    getIt<AuthBloc>().add(const AuthSessionExpired());
  };
}
